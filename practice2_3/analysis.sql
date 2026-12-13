-- 1. Фільтрація
SELECT name FROM sources WHERE status='active' ORDER BY source_id;
-- 2. Підрахунок
SELECT COUNT(*) AS total FROM observations;
-- 3. Об'єднання таблиць
SELECT i.name, o.value FROM observations o JOIN indicators i ON o.indicator_id=i.indicator_id ORDER BY o.observation_id;
