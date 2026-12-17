-- Варіант 3: демонстрація прямого CALL у VS Code.
-- Після 01 і 02 виконайте КОЖЕН блок окремо, в одному сеансі
-- з автокомітом (поза транзакцією). Помилка блоку 2 очікувана.

-- STEP 1. Початковий стан та підготовка двох навчальних пакетів.
DROP TABLE IF EXISTS pg_temp.warning_demo_counts;
CREATE TEMP TABLE warning_demo_counts AS
SELECT (SELECT count(*) FROM oiaz.report) AS reports,
       (SELECT count(*) FROM oiaz.report_item) AS items;
SELECT reports AS before_reports, items AS before_items
FROM warning_demo_counts;

WITH template AS (
    SELECT jsonb_build_object(
        'report_dt', '2026-12-17T10:00:00Z',
        'direction', 'C', 'report_type', 'SITREP',
        'severity', 1,
        'indicators', '[{"metric":"demo_a","value":1},
                        {"metric":"demo_b","value":1}]'::jsonb
    ) AS obj
), ids AS (
    SELECT
        (SELECT unit_id FROM oiaz.unit WHERE unit_code='DEMO-01') AS first_id,
        (SELECT unit_id FROM oiaz.unit WHERE unit_code='DEMO-02') AS second_id,
        (SELECT min(unit_id)-1 FROM oiaz.unit) AS invalid_id
), batches AS (
    SELECT jsonb_build_array(
        obj || jsonb_build_object('unit_id', first_id, 'summary','DEMO-MANUAL-BAD-1'),
        obj || jsonb_build_object('unit_id', second_id, 'summary','DEMO-MANUAL-BAD-2'),
        obj || jsonb_build_object('unit_id', invalid_id, 'summary','DEMO-MANUAL-BAD-3')
    ) AS bad,
    jsonb_build_array(
        obj || jsonb_build_object('unit_id', first_id, 'summary','DEMO-MANUAL-OK-1'),
        obj || jsonb_build_object('unit_id', second_id, 'summary','DEMO-MANUAL-OK-2')
    ) AS good
    FROM template CROSS JOIN ids
)
SELECT set_config('demo.warning_bad', bad::text, false) AS bad_batch,
       set_config('demo.warning_good', good::text, false) AS good_batch
FROM batches;

-- STEP 2. Виділіть і запустіть тільки цей CALL.
-- Очікувана помилка P0001 (третій unit_id не існує).
CALL oiaz.sp_process_warning_package(current_setting('demo.warning_bad')::jsonb);

-- STEP 3. У режимі автокоміту попередня команда вже відкочена.
SELECT reports AS before_reports,
       (SELECT count(*) FROM oiaz.report) AS after_reports,
       items AS before_items,
       (SELECT count(*) FROM oiaz.report_item) AS after_items,
       reports = (SELECT count(*) FROM oiaz.report)
       AND items = (SELECT count(*) FROM oiaz.report_item) AS atomicity_pass
FROM warning_demo_counts;

-- STEP 4. Коректний пакет: два звіти, чотири показники.
BEGIN;
CALL oiaz.sp_process_warning_package(current_setting('demo.warning_good')::jsonb);
COMMIT;

SELECT (SELECT count(*) FROM oiaz.report) - reports AS added_reports,
       (SELECT count(*) FROM oiaz.report_item) - items AS added_items
FROM warning_demo_counts;

SELECT report_id, oiaz.fn_warning_threat_card(report_id) AS card
FROM oiaz.report
WHERE summary IN ('DEMO-MANUAL-OK-1','DEMO-MANUAL-OK-2')
ORDER BY report_id DESC LIMIT 2;
SELECT oiaz.fn_warning_threat_card((SELECT min(report_id)-1 FROM oiaz.report)) AS missing_report;

DROP TABLE warning_demo_counts;
