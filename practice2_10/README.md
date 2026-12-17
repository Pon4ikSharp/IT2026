# Тема 2, заняття 10. Варіант 3

Навчальна демонстрація PL/pgSQL та TCL у PostgreSQL. Предметна область: облік умовних звітів із тестовими індикаторами. Модель оцінює лише повноту даних; вона не прогнозує реальні операції або загрози.

## Структура

- `sql/01_warning_seed.sql` — схема, доповнення CHECK, тестові джерела та початковий звіт.
- `sql/02_warning_routines.sql` — функція і процедура з перевіркою вхідних даних.
- `sql/03_tcl_atomicity_test.sql` — негативні та позитивні тести, SAVEPOINT, COMMIT, ROLLBACK.

Вихідна схема взята з [creations.sql викладача](https://github.com/RomanMykolaichuk/it2025/blob/main/Theme2/Practice28/2026/creations.sql). Зберігаються назви полів, PK/FK, типи та дозволені метрики. Додано три умовні метрики demo_a, demo_b, demo_c у CHECK таблиці report_item. Зв'язки: unit 1:N report, report 1:N report_item.

## Розгортання у VS Code

1. Створити окрему порожню БД PostgreSQL (наприклад, warning_demo) та під'єднатися до неї у VS Code.
2. Відкрити термінал у папці practice2_10. За наявності psql у PATH:

```sh
psql -U postgres -d warning_demo -v ON_ERROR_STOP=1 -f sql/01_warning_seed.sql
psql -U postgres -d warning_demo -v ON_ERROR_STOP=1 -f sql/02_warning_routines.sql
psql -U postgres -d warning_demo -v ON_ERROR_STOP=1 -f sql/03_tcl_atomicity_test.sql
```

Альтернатива: у VS Code через SQL-клієнт виконати файли послідовно як цілі скрипти. Не запускайте окремі рядки тестового файлу в різних сеансах. Не запускайте creations.sql викладача на БД із потрібними даними: він видаляє схему oiaz. Наш seed створює необхідну структуру у свіжій БД та не видаляє таблиць.

## JSON та виклики

Процедура приймає непорожній масив об'єктів. Кожен об'єкт містить unit_id (наявний у unit), report_dt (ISO 8601 з часовим поясом), direction (N/E/S/W/C), severity (1–5), summary (текст), indicators (принаймні два різні коди, додатні цілі value). Дата звіту обчислюється в UTC. report_type фіксовано SITREP.

Перевірити ID тестових джерел:

```sql
SELECT unit_id, unit_code FROM oiaz.unit WHERE unit_code LIKE 'DEMO-%';
```

Приклад структури JSON (unit_id = 1 лише приклад, підставити фактичний ID):

```json
[
  {
    "unit_id": 1,
    "report_dt": "2026-12-17T10:00:00Z",
    "direction": "C",
    "severity": 1,
    "summary": "DEMO-MANUAL",
    "indicators": [
      {"metric":"demo_a","value":1},
      {"metric":"demo_b","value":1}
    ]
  }
]
```

Приклад CALL, що автоматично знаходить тестове джерело:

```sql
DO $$
DECLARE v_id bigint;
BEGIN
  SELECT unit_id INTO STRICT v_id FROM oiaz.unit WHERE unit_code='DEMO-01';
  CALL oiaz.sp_process_warning_package(jsonb_build_array(jsonb_build_object(
    'unit_id',v_id,'report_dt','2026-12-17T10:00:00Z',
    'direction','C','severity',1,'summary','DEMO-MANUAL',
    'indicators','[{"metric":"demo_a","value":1},{"metric":"demo_b","value":1}]'::jsonb
  )));
END $$;
SELECT oiaz.fn_warning_threat_card(report_id)
FROM oiaz.report WHERE summary='DEMO-MANUAL' ORDER BY report_id DESC LIMIT 1;
SELECT oiaz.fn_warning_threat_card(NULL::bigint);
```

Функція використовує JOIN, COUNT DISTINCT, GROUP BY; повертає код джерела, дату, напрямок, кількість тестових індикаторів, оцінку повноти або повідомлення про відсутній звіт.

## Перевірка атомарності

Тестовий скрипт фіксує початкові count(*) обох таблиць. Пакет з 3 записів має два валідні об'єкти та третій з неіснуючим unit_id. RAISE EXCEPTION у третьому записі скасовує попередні INSERT цього CALL. Обробник EXCEPTION у DO дозволяє продовжити тест і порівняти count(*). Збереження частини пакета вважається провалом.

Очікувані результати на свіжій БД після 01, 02 (приклад, не фактичний журнал виконання):

| Перевірка | Очікуваний результат |
|---|---|
| Початковий стан | 1 звіт, 2 індикатори |
| Некоректний package | 1 → 1 звіт, 2 → 2 індикатори |
| Один індикатор | RAISE EXCEPTION |
| ROLLBACK TO SAVEPOINT | true, true |
| Коректний пакет і COMMIT | +2 звіти, +4 індикатори |
| Підсумок | 3 звіти, 6 індикаторів |
| Функція для NULL | повідомлення про відсутність |
| Функція для коректного звіту | 2 індикатори; достатня повнота навчальних даних |

Повторний запуск 03 додає ще два позитивні звіти; перевірки використовують відносні зміни від поточних count(*). ID можуть мати пропуски: значення sequence не відкочуються разом з INSERT.

Для захисту продемонструвати 03, повідомлення NOTICE, таблиці before/after, результат SELECT. Тести містять програмні перевірки з RAISE EXCEPTION для невідповідності очікуваній зміні. Фактичний запуск потрібен у локальній PostgreSQL; у середовищі підготовки сервер PostgreSQL недоступний.

## Джерела

- [Схема викладача](https://github.com/RomanMykolaichuk/it2025/tree/main/Theme2/Practice28/2026)
- [PostgreSQL 16: PL/pgSQL](https://www.postgresql.org/docs/16/plpgsql.html)
- [PostgreSQL 16: RAISE](https://www.postgresql.org/docs/16/plpgsql-errors-and-messages.html)
- [PostgreSQL 16: Transactions](https://www.postgresql.org/docs/16/tutorial-transactions.html)
