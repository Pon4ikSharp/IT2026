# Тема 2. Заняття 10. Варіант 3

**Обробка інформації засобами бази даних: PL/pgSQL (FUNCTION, PROCEDURE), TCL.**

Навчальний проєкт демонструє обробку умовних звітів із нейтральними тестовими індикаторами. Висновок у картці характеризує повноту навчальних даних, а не ймовірність реальних воєнних операцій.

## 1. Матеріали викладача і відповідність завданню

- [Завдання_Т2_З10.docx](https://github.com/RomanMykolaichuk/it2025/blob/main/Theme2/Practice28/2026/2_8/%D0%97%D0%B0%D0%B2%D0%B4%D0%B0%D0%BD%D0%BD%D1%8F_%D0%A22_%D0%9710.docx) — офіційна умова заняття 10, варіант 3: FUNCTION, PROCEDURE, пакет із трьох звітів і доказ атомарності.

- [Practice210/2026/task.md](https://github.com/RomanMykolaichuk/it2025/blob/main/Theme2/Practice210/2026/task.md) — методика: коротка картка звіту, один SELECT з JOIN та агрегацією, JSONB, процедура, перевірка дублікатів.
- [Practice28/2026/creations.sql](https://github.com/RomanMykolaichuk/it2025/blob/main/Theme2/Practice28/2026/creations.sql) — навчальна структура oiaz.
- [Practice28/2026/2_8/практика_2_8](https://github.com/RomanMykolaichuk/it2025/tree/main/Theme2/Practice28/2026/2_8) — CROSS JOIN, JOIN, GROUP BY та агрегати у прикладах.

Схема збережена: `unit(unit_id PK, unit_code, unit_name)`, `report(report_id PK, unit_id FK, report_date, report_dt, direction, report_type, severity, summary)`, `report_item(item_id PK, report_id FK, metric, value)`. Зв'язки 1:N між unit та report і між report та report_item. Додано до CHECK три умовні метрики demo_a, demo_b, demo_c, не видаляючи попередні значення; усі п'ять індексів із навчальної структури збережено.

Примітка: у task.md для загального прикладу процедури вказано severity=0, але CHECK вихідної схеми дозволяє тільки 1–5. У проєкті застосовано діапазон 1–5, сумісний з реальною навчальною БД. Тригери аудиту з загального task.md є окремим завданням і не входять до індивідуального варіанта, наведеного в умові.

## 2. Файли

| Файл | Призначення |
|---|---|
| sql/01_warning_seed.sql | Створення/адаптація схеми та детерміновані тестові дані |
| sql/02_warning_routines.sql | fn_warning_threat_card(bigint), sp_process_warning_package(jsonb) |
| sql/03_tcl_atomicity_test.sql | 9 автоматичних перевірок, TCL, SELECT count(*) |
| sql/04_manual_demo.sql | Покроковий прямий CALL у VS Code, явна помилка, повторний count(*) і позитивний пакет |
| tests/manual_demo_output.txt | Фактичний результат запуску блоків 04 на двох БД |
| tests/verify.mjs | Додатковий запуск на вбудованому PostgreSQL, у тому числі прямий CALL |
| tests/package.json | Фіксована версія PGlite |
| tests/test_output.txt | Фактичний журнал двох запусків |

## 3. Розгортання у VS Code

Створити **окрему** порожню БД PostgreSQL, наприклад warning_demo. Відкрити папку practice2_10 в VS Code. У терміналі, якщо psql у PATH:

```sh
psql -U postgres -d warning_demo -v ON_ERROR_STOP=1 -f sql/01_warning_seed.sql
psql -U postgres -d warning_demo -v ON_ERROR_STOP=1 -f sql/02_warning_routines.sql
psql -U postgres -d warning_demo -v ON_ERROR_STOP=1 -f sql/03_tcl_atomicity_test.sql
```

Або запустити ці три файли послідовно через розширення PostgreSQL у VS Code. Тестовий файл 03 треба виконувати в одному сеансі, бо він використовує тимчасові таблиці, транзакції та SAVEPOINT.

Наявна база викладача також підтримується. Не запускайте creations.sql на робочій базі: цей файл починається з DROP SCHEMA CASCADE. У нашій реалізації таблиці та наявні записи не видаляються.

## 4. Специфікація JSON

Пакет — непорожній масив звітів.

| Поле | Тип | Правило |
|---|---|---|
| unit_id | JSON number (bigint) | Наявний ID у unit |
| report_dt | string | ISO 8601 із часовим поясом, секунди обов'язкові |
| direction | string | N, E, S, W або C |
| report_type | string | SITREP, SPOTREP, LOGREP; за замовчуванням SITREP |
| severity | number | Ціле 1–5 |
| summary | string | Непорожній текст |
| indicators | array | Не менше двох різних кодів demo_a, demo_b, demo_c; value — додатне ціле у діапазоні integer |

### CALL (свіжа БД)

Спочатку з'ясуйте фактичні ID:

```sql
SELECT unit_id, unit_code FROM oiaz.unit WHERE unit_code LIKE 'DEMO-%';
```

У свіжій БД після 01 тестові ID — 1 і 2. У базі викладача вони зазвичай 6 і 7; використовуйте результат SELECT. Приклад одного коректного запису:

```sql
CALL oiaz.sp_process_warning_package('[
  {
    "unit_id": 1,
    "report_dt": "2026-12-17T10:00:00Z",
    "direction": "C",
    "report_type": "SITREP",
    "severity": 1,
    "summary": "DEMO-MANUAL",
    "indicators": [
      {"metric": "demo_a", "value": 1},
      {"metric": "demo_b", "value": 1}
    ]
  }
]'::jsonb);
SELECT oiaz.fn_warning_threat_card(report_id) AS card
FROM oiaz.report WHERE summary = 'DEMO-MANUAL'
ORDER BY report_id DESC LIMIT 1;
SELECT oiaz.fn_warning_threat_card(0) AS missing_report;
```

Функція використовує JOIN, COUNT DISTINCT з FILTER та GROUP BY; повертає код джерела, дату, напрямок, тип, критичність, кількість різних тестових показників і оцінку їх повноти. Процедура виконує INSERT ... RETURNING для звіту, потім вставляє показники, зв'язані з отриманим report_id. Внутрішнього COMMIT немає.

## 5. Реальні результати автоматичних тестів

Файли 01–03 виконано у PostgreSQL 19.0 (PGlite 0.6.3, вбудований рушій PostgreSQL). Повний незмінений текстовий вивід: [tests/test_output.txt](tests/test_output.txt).

| Тест | Сценарій | Фактичний результат |
|---|---|---|
| T1 | Три звіти; третій unit_id відсутній | PASS; приріст 0 / 0 |
| T2 | JSON object замість array | PASS; RAISE EXCEPTION |
| T3 | Порожній масив | PASS; RAISE EXCEPTION |
| T4 | Лише один індикатор | PASS; RAISE EXCEPTION |
| T5 | Дублікати метрики | PASS; RAISE EXCEPTION |
| T6 | ROLLBACK TO SAVEPOINT | PASS; приріст 1 / 2 перед відкатом, 0 / 0 після |
| T7 | Повний ROLLBACK | PASS; приріст 1 / 2 перед відкатом, 0 / 0 після |
| T8 | Два коректні звіти та COMMIT | PASS; приріст 2 / 4 |
| T9 | Функція для наявного і відсутнього ID | PASS |

Порівняння count(*) у двох незалежних БД:

| Набір | До помилкового пакета | Після помилкового пакета | Після коректного пакета |
|---|---:|---:|---:|
| Свіжа БД, звітів | 1 | 1 | 3 |
| Свіжа БД, показників | 2 | 2 | 6 |
| БД викладача, звітів | 20 001 | 20 001 | 20 003 |
| БД викладача, показників | 100 002 | 100 002 | 100 006 |

У другому запуску оригінальний creations.sql сформував 20 000 звітів і 100 000 показників; seed додав один звіт та два показники. Окремий прямий CALL передав два коректні звіти та третій з unit_id=0. Клієнт отримав помилку P0001:

```text
Direct CALL ERROR: P0001 Запис 3: unit_id 0 не існує
Direct CALL counts: {"before":{"reports":20003,"items":100006},"after":{"reports":20003,"items":100006}}
PASS: actual SQL error reached the client; no rows persisted.
```

Після помилки не збережено жодного нового запису. Пропуски в report_id можливі: sequence не відкочується разом зі вставкою.

### Самостійне відтворення журналу (необов'язково)

Потрібен Node.js. У папці tests:

```sh
npm install
npm test
```

Для порівняння з повною базою викладача, збережіть його creations.sql окремим файлом і передайте шлях:

```sh
node verify.mjs /path/to/creations.sql
```

Це створює незалежні тимчасові БД у пам'яті й не використовує робочу базу. Звичайний запуск трьох SQL-файлів у PostgreSQL через VS Code не потребує Node.js.

## 6. Практичний захист

Для прямої демонстрації відкрийте `sql/04_manual_demo.sql` після виконання 01 і 02. Виділяйте й запускайте блоки STEP 1–4 окремо в одному підключенні з автокомітом (не обгортайте весь файл у транзакцію). STEP 2 навмисно спричиняє помилку `P0001`, STEP 3 має показати `atomicity_pass = true`, STEP 4 — `added_reports = 2`, `added_items = 4` і картки. Якщо клієнт вимкнув автокоміт і транзакція стала aborted, виконайте ROLLBACK та повторіть демонстрацію з STEP 1. Фактичний результат окремих SQL-викликів у PGlite: [tests/manual_demo_output.txt](tests/manual_demo_output.txt).

1. Показати репозиторій, README, структуру JSON.
2. Запустити файли 01 і 02, виконати SELECT з навчальної таблиці.
3. Запустити 03 та показати T1: незмінні counts обох таблиць; потім T6, T7, T8.
4. Показати картки двох коректних звітів, результат функції для відсутнього ID.
5. Пояснити різницю: FUNCTION викликають через SELECT, PROCEDURE — через CALL; TCL керує фіксацією або відкатом змін.

Фактичні результати збережено з PGlite PostgreSQL 19.0. Для захисту запустити файли на власному сервері PostgreSQL у VS Code. Повторний запуск 03 створює два додаткових коректних звіти; тест порівнює відносні прирости.

## 7. Джерела

- [PostgreSQL 16: PL/pgSQL](https://www.postgresql.org/docs/16/plpgsql.html)
- [PostgreSQL 16: Errors and Messages](https://www.postgresql.org/docs/16/plpgsql-errors-and-messages.html)
- [PostgreSQL 16: Transactions](https://www.postgresql.org/docs/16/tutorial-transactions.html)
