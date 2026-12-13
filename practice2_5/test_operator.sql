\set ON_ERROR_STOP on
SELECT current_user,current_database();
BEGIN;
INSERT INTO training.documents(reg_no,title,created_on,department_id,type_id)
VALUES ('LAB-TEST','Test access',CURRENT_DATE,1,1) RETURNING document_id,status;
UPDATE training.documents SET status='review' WHERE reg_no='LAB-TEST';
SELECT reg_no,status FROM training.documents WHERE reg_no='LAB-TEST';
ROLLBACK;
\set ON_ERROR_STOP off
\echo Expected SQLSTATE 42501
BEGIN;
DELETE FROM training.documents WHERE reg_no='D-001';
\echo SQLSTATE :SQLSTATE
ROLLBACK;
BEGIN;
UPDATE training.departments SET name='Test' WHERE department_id=1;
\echo SQLSTATE :SQLSTATE
ROLLBACK;
