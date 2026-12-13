\set ON_ERROR_STOP on
SELECT current_user,current_database();
SELECT reg_no,title,status FROM training.documents ORDER BY reg_no;
\set ON_ERROR_STOP off
\echo Expected SQLSTATE 42501
BEGIN;
UPDATE training.documents SET status='approved' WHERE reg_no='D-004';
\echo SQLSTATE :SQLSTATE
ROLLBACK;
BEGIN;
CREATE TABLE training.analyst_test(id integer);
\echo SQLSTATE :SQLSTATE
ROLLBACK;
