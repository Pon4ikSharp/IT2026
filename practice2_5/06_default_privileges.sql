BEGIN;
CREATE TABLE training.test_access(id integer PRIMARY KEY);
INSERT INTO training.test_access VALUES(1);
SELECT has_table_privilege('lab25_analyst','training.test_access','SELECT') AS expected_true;
SET LOCAL ROLE lab25_analyst;
SELECT * FROM training.test_access;
RESET ROLE;
ROLLBACK;
