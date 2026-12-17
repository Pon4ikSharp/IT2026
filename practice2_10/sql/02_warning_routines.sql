BEGIN;
CREATE OR REPLACE FUNCTION oiaz.fn_warning_threat_card(p_report_id BIGINT)
RETURNS TEXT LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_code TEXT;
    v_date DATE;
    v_direction TEXT;
    v_count BIGINT;
BEGIN
    SELECT u.unit_code, r.report_date, r.direction,
           count(DISTINCT i.metric) FILTER (WHERE i.metric IN ('demo_a','demo_b','demo_c') AND i.value > 0)
    INTO v_code,v_date,v_direction,v_count
    FROM oiaz.report r
    JOIN oiaz.unit u ON u.unit_id=r.unit_id
    LEFT JOIN oiaz.report_item i ON i.report_id=r.report_id
    WHERE r.report_id=p_report_id
    GROUP BY u.unit_code,r.report_date,r.direction;
    IF NOT FOUND THEN
        RETURN format('Звіт ID %s не знайдено', coalesce(p_report_id::text,'NULL'));
    END IF;
    RETURN format('ID: %s; код: %s; дата: %s; напрямок: %s; тестові індикатори: %s; висновок: %s',
        p_report_id,v_code,v_date,v_direction,v_count,
        CASE WHEN v_count>=2 THEN 'достатня повнота навчальних даних'
             ELSE 'недостатня повнота навчальних даних' END);
END;
$$;

CREATE OR REPLACE PROCEDURE oiaz.sp_process_warning_package(p_batch JSONB)
LANGUAGE plpgsql AS $$
DECLARE
    v_row JSONB;
    v_item JSONB;
    v_unit BIGINT;
    v_report BIGINT;
    v_dt TIMESTAMPTZ;
    v_idx INT := 0;
    v_metrics TEXT[];
BEGIN
    IF jsonb_typeof(p_batch) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Пакет має бути JSON-масивом';
    END IF;
    IF jsonb_array_length(p_batch)=0 THEN
        RAISE EXCEPTION 'Пакет не може бути порожнім';
    END IF;
    FOR v_row IN SELECT value FROM jsonb_array_elements(p_batch) LOOP
        v_idx := v_idx+1;
        IF jsonb_typeof(v_row) IS DISTINCT FROM 'object'
           OR jsonb_typeof(v_row->'unit_id') IS DISTINCT FROM 'number'
           OR coalesce(v_row->>'unit_id','') !~ '^-?[0-9]+$' THEN
            RAISE EXCEPTION 'Запис %: некоректний unit_id', v_idx;
        END IF;
        v_unit := (v_row->>'unit_id')::bigint;
        IF NOT EXISTS (SELECT 1 FROM oiaz.unit WHERE unit_id=v_unit) THEN
            RAISE EXCEPTION 'Запис %: unit_id % не існує',v_idx,v_unit;
        END IF;
        IF jsonb_typeof(v_row->'indicators') IS DISTINCT FROM 'array' THEN
            RAISE EXCEPTION 'Запис %: indicators має бути масивом',v_idx;
        END IF;
        v_metrics := ARRAY[]::text[];
        FOR v_item IN SELECT value FROM jsonb_array_elements(v_row->'indicators') LOOP
            IF jsonb_typeof(v_item) IS DISTINCT FROM 'object'
               OR coalesce(v_item->>'metric','') NOT IN ('demo_a','demo_b','demo_c')
               OR jsonb_typeof(v_item->'value') IS DISTINCT FROM 'number'
               OR coalesce(v_item->>'value','') !~ '^[1-9][0-9]*$' THEN
                RAISE EXCEPTION 'Запис %: некоректний тестовий індикатор',v_idx;
            END IF;
            IF (v_item->>'metric') = ANY(v_metrics) THEN
                RAISE EXCEPTION 'Запис %: повторний індикатор',v_idx;
            END IF;
            v_metrics := array_append(v_metrics,v_item->>'metric');
        END LOOP;
        IF cardinality(v_metrics)<2 THEN
            RAISE EXCEPTION 'Запис %: потрібно щонайменше два різні індикатори',v_idx;
        END IF;
        IF coalesce(v_row->>'direction','') NOT IN ('N','E','S','W','C')
           OR nullif(trim(v_row->>'summary'),'') IS NULL
           OR coalesce(v_row->>'severity','') !~ '^[1-5]$'
           OR nullif(v_row->>'report_dt','') IS NULL THEN
            RAISE EXCEPTION 'Запис %: некоректні обов’язкові поля звіту',v_idx;
        END IF;
        v_dt := (v_row->>'report_dt')::timestamptz;
        INSERT INTO oiaz.report(report_date,report_dt,unit_id,direction,report_type,severity,summary)
        VALUES ((v_dt AT TIME ZONE 'UTC')::date,v_dt,v_unit,v_row->>'direction',
                'SITREP',(v_row->>'severity')::smallint,v_row->>'summary')
        RETURNING report_id INTO v_report;
        INSERT INTO oiaz.report_item(report_id,metric,value)
        SELECT v_report, x->>'metric',(x->>'value')::int
        FROM jsonb_array_elements(v_row->'indicators') AS t(x);
    END LOOP;
    -- COMMIT усередині відсутній: пакет є єдиною атомарною операцією.
END;
$$;
COMMIT;
