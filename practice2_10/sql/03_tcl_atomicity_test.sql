-- Виконувати весь файл одним сеансом після 01 та 02.
-- Усі об'єкти і значення є умовними навчальними прикладами.
BEGIN;
CREATE TEMP TABLE warning_before ON COMMIT DROP AS
SELECT (SELECT count(*) FROM oiaz.report) AS reports,
       (SELECT count(*) FROM oiaz.report_item) AS items;

CREATE TEMP TABLE warning_payload ON COMMIT DROP AS
SELECT jsonb_build_object(
  'unit_id',unit_id,'report_dt','2026-12-17T10:00:00Z',
  'direction','C','severity',1,'summary','DEMO-TEST',
  'indicators','[{"metric":"demo_a","value":1},{"metric":"demo_b","value":1}]'::jsonb
) AS obj FROM oiaz.unit WHERE unit_code='DEMO-01';

-- 1. Два валідні звіти та третій з неіснуючим unit_id.
-- EXCEPTION створює підтранзакцію: зміни CALL відкочуються до обробника.
DO $$
DECLARE v_obj JSONB; v_bad JSONB;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    SELECT v_obj || jsonb_build_object('unit_id', coalesce(min(unit_id),0)-1)
    INTO v_bad FROM oiaz.unit;
    BEGIN
        CALL oiaz.sp_process_warning_package(jsonb_build_array(v_obj,v_obj,v_bad));
        RAISE EXCEPTION USING ERRCODE='ZX001', MESSAGE='Тест не пройдено: помилки не було';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'Запис 3: unit_id % не існує' THEN RAISE; END IF;
        RAISE NOTICE 'Очікувана помилка: %',SQLERRM;
    END;
END $$;

SELECT reports AS before_reports,(SELECT count(*) FROM oiaz.report) AS after_reports,
       items AS before_items,(SELECT count(*) FROM oiaz.report_item) AS after_items
FROM warning_before;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM warning_before WHERE reports<>(SELECT count(*) FROM oiaz.report)
               OR items<>(SELECT count(*) FROM oiaz.report_item)) THEN
        RAISE EXCEPTION 'FAIL: часткове збереження';
    END IF;
    RAISE NOTICE 'PASS: жодного нового запису після помилкового пакета';
END $$;

-- 2. Негативний тест: лише один індикатор.
DO $$
DECLARE v_obj JSONB;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    BEGIN
        CALL oiaz.sp_process_warning_package(jsonb_build_array(
            jsonb_set(v_obj,'{indicators}','[{"metric":"demo_a","value":1}]'::jsonb)));
        RAISE EXCEPTION USING ERRCODE='ZX002', MESSAGE='Тест не пройдено: помилки не було';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE '%щонайменше два різні індикатори' THEN RAISE; END IF;
        RAISE NOTICE 'PASS: %',SQLERRM;
    END;
END $$;

-- 3. SAVEPOINT: успішний запис, потім контрольований відкат.
SAVEPOINT demo_save;
DO $$ DECLARE v_obj JSONB;
BEGIN SELECT obj INTO STRICT v_obj FROM warning_payload;
      CALL oiaz.sp_process_warning_package(jsonb_build_array(v_obj));
END $$;
ROLLBACK TO SAVEPOINT demo_save;
RELEASE SAVEPOINT demo_save;
SELECT reports=(SELECT count(*) FROM oiaz.report) AS savepoint_reports_ok,
       items=(SELECT count(*) FROM oiaz.report_item) AS savepoint_items_ok
FROM warning_before;

-- 4. Коректний пакет із двох записів, COMMIT.
DO $$ DECLARE v_obj JSONB;
BEGIN SELECT obj INTO STRICT v_obj FROM warning_payload;
      CALL oiaz.sp_process_warning_package(jsonb_build_array(
          v_obj || '{"summary":"DEMO-OK-1"}'::jsonb,
          v_obj || '{"summary":"DEMO-OK-2"}'::jsonb));
END $$;
SELECT (SELECT count(*) FROM oiaz.report)-reports AS added_reports,
       (SELECT count(*) FROM oiaz.report_item)-items AS added_items
FROM warning_before;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM warning_before WHERE reports+2<>(SELECT count(*) FROM oiaz.report)
               OR items+4<>(SELECT count(*) FROM oiaz.report_item)) THEN
        RAISE EXCEPTION 'FAIL: неправильна кількість записів';
    END IF;
    RAISE NOTICE 'PASS: +2 звіти, +4 індикатори';
END $$;
COMMIT;

SELECT oiaz.fn_warning_threat_card(report_id)
FROM oiaz.report WHERE summary IN ('DEMO-OK-1','DEMO-OK-2')
ORDER BY report_id DESC LIMIT 2;
SELECT oiaz.fn_warning_threat_card(NULL::bigint) AS missing_report;
-- Явний ROLLBACK: окрема порожня транзакція для демонстрації.
BEGIN;
SELECT count(*) AS persisted_reports FROM oiaz.report;
ROLLBACK;
