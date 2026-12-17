-- Навчальна схема за зразком creations.sql викладача.
-- Усі нові дані умовні. Наявні таблиці та записи не видаляються.
BEGIN;
CREATE SCHEMA IF NOT EXISTS oiaz;
CREATE TABLE IF NOT EXISTS oiaz.unit (
    unit_id BIGSERIAL PRIMARY KEY,
    unit_code TEXT NOT NULL UNIQUE,
    unit_name TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS oiaz.report (
    report_id BIGSERIAL PRIMARY KEY,
    report_date DATE NOT NULL,
    report_dt TIMESTAMPTZ NOT NULL,
    unit_id BIGINT NOT NULL REFERENCES oiaz.unit(unit_id),
    direction TEXT NOT NULL CHECK (direction IN ('N','E','S','W','C')),
    report_type TEXT NOT NULL CHECK (report_type IN ('SITREP','SPOTREP','LOGREP')),
    severity SMALLINT NOT NULL CHECK (severity BETWEEN 1 AND 5),
    summary TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS oiaz.report_item (
    item_id BIGSERIAL PRIMARY KEY,
    report_id BIGINT NOT NULL REFERENCES oiaz.report(report_id) ON DELETE CASCADE,
    metric TEXT NOT NULL,
    value INT NOT NULL CHECK (value >= 0)
);
-- Зберігаємо дозволені метрики вихідної схеми та додаємо нейтральні
-- навчальні коди; назва CHECK відповідає автоматичній назві PostgreSQL.
ALTER TABLE oiaz.report_item DROP CONSTRAINT IF EXISTS report_item_metric_check;
ALTER TABLE oiaz.report_item ADD CONSTRAINT report_item_metric_check
CHECK (metric IN ('engagements','enemy_kia','enemy_eq','drone_mentions','ew_mentions',
                  'demo_a','demo_b','demo_c'));
CREATE INDEX IF NOT EXISTS report_date_idx ON oiaz.report(report_date);
CREATE INDEX IF NOT EXISTS report_dt_idx ON oiaz.report(report_dt);
CREATE INDEX IF NOT EXISTS report_item_metric_idx ON oiaz.report_item(metric);
CREATE INDEX IF NOT EXISTS report_item_report_idx ON oiaz.report_item(report_id);
CREATE INDEX IF NOT EXISTS report_unit_dt_idx ON oiaz.report(unit_id, report_dt DESC);

INSERT INTO oiaz.unit(unit_code,unit_name)
VALUES ('DEMO-01','Тестове джерело 1'),('DEMO-02','Тестове джерело 2')
ON CONFLICT (unit_code) DO NOTHING;

WITH r AS (
    INSERT INTO oiaz.report(report_date,report_dt,unit_id,direction,report_type,severity,summary)
    SELECT DATE '2026-12-17', TIMESTAMPTZ '2026-12-17 09:00:00+00',
           u.unit_id,'C','SITREP',1,'DEMO-SEED'
    FROM oiaz.unit u
    WHERE u.unit_code='DEMO-01'
      AND NOT EXISTS (SELECT 1 FROM oiaz.report WHERE summary='DEMO-SEED' AND unit_id=u.unit_id)
    RETURNING report_id
)
INSERT INTO oiaz.report_item(report_id,metric,value)
SELECT r.report_id, m.metric, 1 FROM r CROSS JOIN (VALUES ('demo_a'),('demo_b')) m(metric);
COMMIT;
