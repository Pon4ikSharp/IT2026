-- Виконати файл в одному сеансі після 01 та 02.
-- Тести самі зупиняють виконання, якщо очікування не справдилися.
BEGIN;
CREATE TEMP TABLE warning_before ON COMMIT PRESERVE ROWS AS
SELECT (SELECT count(*) FROM oiaz.report) AS reports,
       (SELECT count(*) FROM oiaz.report_item) AS items;

CREATE TEMP TABLE warning_payload ON COMMIT PRESERVE ROWS AS
SELECT jsonb_build_object(
    'unit_id', unit_id, 'report_dt', '2026-12-17T10:00:00Z',
    'direction', 'C', 'report_type', 'SITREP', 'severity', 1,
    'summary', 'DEMO-TEST',
    'indicators', '[{"metric":"demo_a","value":1},{"metric":"demo_b","value":1}]'::jsonb
) AS obj FROM oiaz.unit WHERE unit_code = 'DEMO-01';

-- T1. Третій неправильний запис відкатує два вже вставлені звіти.
-- EXCEPTION у вкладеному блоці створює підтранзакцію.
DO $$
DECLARE v_obj JSONB; v_bad JSONB; v_second JSONB;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    SELECT v_obj || jsonb_build_object('unit_id', unit_id, 'summary', 'DEMO-BAD-2')
    INTO STRICT v_second FROM oiaz.unit WHERE unit_code = 'DEMO-02';
    SELECT v_obj || jsonb_build_object('unit_id', coalesce(min(unit_id),0)-1, 'summary', 'DEMO-BAD-3')
    INTO v_bad FROM oiaz.unit;

    BEGIN
        CALL oiaz.sp_process_warning_package(jsonb_build_array(
            v_obj || '{"summary":"DEMO-BAD-1"}'::jsonb, v_second, v_bad));
        RAISE EXCEPTION USING ERRCODE = 'ZX001', MESSAGE = 'FAIL T1: помилки не було';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'Запис 3: unit_id % не існує' THEN RAISE; END IF;
        RAISE NOTICE 'T1: %', SQLERRM;
    END;
    IF EXISTS (
        SELECT 1 FROM warning_before
        WHERE reports <> (SELECT count(*) FROM oiaz.report)
           OR items <> (SELECT count(*) FROM oiaz.report_item)
    ) THEN RAISE EXCEPTION 'FAIL T1: часткове збереження'; END IF;
    RAISE NOTICE 'PASS T1: обидві таблиці незмінні';
END $$;

SELECT 'T1: atomicity' AS test, reports AS before_reports,
       (SELECT count(*) FROM oiaz.report) AS after_reports,
       items AS before_items,
       (SELECT count(*) FROM oiaz.report_item) AS after_items
FROM warning_before;

-- T2–T5. Перевірки JSON та двох різних показників.
DO $$
DECLARE v_obj JSONB; v_case RECORD;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    FOR v_case IN
        SELECT * FROM (VALUES
            ('T2', '{}'::jsonb, 'Пакет має бути JSON-масивом'),
            ('T3', '[]'::jsonb, 'Пакет не може бути порожнім'),
            ('T4', jsonb_build_array(jsonb_set(v_obj,'{indicators}',
                '[{"metric":"demo_a","value":1}]'::jsonb)), 'Запис 1: потрібно щонайменше два різні індикатори'),
            ('T5', jsonb_build_array(jsonb_set(v_obj,'{indicators}',
                '[{"metric":"demo_a","value":1},{"metric":"demo_a","value":2}]'::jsonb)),
                'Запис 1: повторний індикатор demo_a')
        ) AS t(label, payload, expected_error)
    LOOP
        BEGIN
            CALL oiaz.sp_process_warning_package(v_case.payload);
            RAISE EXCEPTION USING ERRCODE='ZX002', MESSAGE='FAIL: помилки не було';
        EXCEPTION WHEN raise_exception THEN
            IF SQLERRM <> v_case.expected_error THEN RAISE; END IF;
            RAISE NOTICE 'PASS %: %', v_case.label, SQLERRM;
        END;
    END LOOP;
    IF EXISTS (
        SELECT 1 FROM warning_before
        WHERE reports <> (SELECT count(*) FROM oiaz.report)
           OR items <> (SELECT count(*) FROM oiaz.report_item)
    ) THEN RAISE EXCEPTION 'FAIL T2–T5: база змінилась'; END IF;
END $$;

-- T6. SAVEPOINT: запис є в транзакції до відкату, після нього зникає.
SAVEPOINT demo_save;
DO $$ DECLARE v_obj JSONB;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    CALL oiaz.sp_process_warning_package(jsonb_build_array(v_obj));
END $$;
SELECT 'T6: before ROLLBACK TO' AS test,
       (SELECT count(*) FROM oiaz.report) - reports AS report_delta,
       (SELECT count(*) FROM oiaz.report_item) - items AS item_delta FROM warning_before;
ROLLBACK TO SAVEPOINT demo_save;
RELEASE SAVEPOINT demo_save;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM warning_before WHERE reports <> (SELECT count(*) FROM oiaz.report)
        OR items <> (SELECT count(*) FROM oiaz.report_item)) THEN
        RAISE EXCEPTION 'FAIL T6: SAVEPOINT'; END IF;
    RAISE NOTICE 'PASS T6: ROLLBACK TO SAVEPOINT';
END $$;
SELECT 'T6: after ROLLBACK TO' AS test,
       (SELECT count(*) FROM oiaz.report) - reports AS report_delta,
       (SELECT count(*) FROM oiaz.report_item) - items AS item_delta FROM warning_before;
COMMIT;

-- T7. Повний ROLLBACK реально скасовує запис, створений у транзакції.
BEGIN;
DO $$ DECLARE v_obj JSONB;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    CALL oiaz.sp_process_warning_package(jsonb_build_array(v_obj));
END $$;
SELECT 'T7: before ROLLBACK' AS test,
       (SELECT count(*) FROM oiaz.report) - reports AS report_delta,
       (SELECT count(*) FROM oiaz.report_item) - items AS item_delta FROM warning_before;
ROLLBACK;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM warning_before WHERE reports <> (SELECT count(*) FROM oiaz.report)
        OR items <> (SELECT count(*) FROM oiaz.report_item)) THEN
        RAISE EXCEPTION 'FAIL T7: ROLLBACK'; END IF;
    RAISE NOTICE 'PASS T7: повний ROLLBACK';
END $$;
SELECT 'T7: after ROLLBACK' AS test,
       (SELECT count(*) FROM oiaz.report) - reports AS report_delta,
       (SELECT count(*) FROM oiaz.report_item) - items AS item_delta FROM warning_before;

-- T8. Позитивний пакет. COMMIT зберігає рівно два звіти і чотири показники.
BEGIN;
DO $$ DECLARE v_obj JSONB; v_second JSONB;
BEGIN
    SELECT obj INTO STRICT v_obj FROM warning_payload;
    SELECT v_obj || jsonb_build_object('unit_id', unit_id, 'summary', 'DEMO-OK-2',
        'report_type', 'SPOTREP') INTO STRICT v_second
    FROM oiaz.unit WHERE unit_code = 'DEMO-02';
    CALL oiaz.sp_process_warning_package(jsonb_build_array(
        v_obj || '{"summary":"DEMO-OK-1"}'::jsonb, v_second));
END $$;
COMMIT;

SELECT 'T8: after COMMIT' AS test,
       reports AS before_reports, (SELECT count(*) FROM oiaz.report) AS after_reports,
       items AS before_items, (SELECT count(*) FROM oiaz.report_item) AS after_items,
       (SELECT count(*) FROM oiaz.report) - reports AS added_reports,
       (SELECT count(*) FROM oiaz.report_item) - items AS added_items FROM warning_before;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM warning_before WHERE reports+2 <> (SELECT count(*) FROM oiaz.report)
        OR items+4 <> (SELECT count(*) FROM oiaz.report_item)) THEN
        RAISE EXCEPTION 'FAIL T8: неправильна кількість записів'; END IF;
    RAISE NOTICE 'PASS T8: +2 звіти, +4 індикатори після COMMIT';
END $$;

-- T9. Дві картки та відсутній report_id (не існує у поточній базі).
SELECT report_id, oiaz.fn_warning_threat_card(report_id) AS warning_card
FROM oiaz.report WHERE summary IN ('DEMO-OK-1','DEMO-OK-2')
ORDER BY report_id DESC LIMIT 2;
SELECT oiaz.fn_warning_threat_card((SELECT min(report_id)-1 FROM oiaz.report)) AS missing_report;
DO $$
DECLARE v_id BIGINT; v_card TEXT;
BEGIN
    SELECT report_id INTO STRICT v_id FROM oiaz.report WHERE summary='DEMO-OK-1'
    ORDER BY report_id DESC LIMIT 1;
    v_card := oiaz.fn_warning_threat_card(v_id);
    IF v_card NOT LIKE '%тестові індикатори: 2; висновок: достатня повнота навчальних даних'
       OR oiaz.fn_warning_threat_card(NULL::bigint) <> 'Звіт ID NULL не знайдено' THEN
        RAISE EXCEPTION 'FAIL T9: результат функції'; END IF;
    RAISE NOTICE 'PASS T9: картка та повідомлення про відсутній звіт';
END $$;
DROP TABLE warning_payload;
DROP TABLE warning_before;
