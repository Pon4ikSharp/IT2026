\set ON_ERROR_STOP on
SELECT current_user,current_database();
SELECT reg_no,title FROM training.documents;
SELECT name FROM training.document_types;
\set ON_ERROR_STOP off
\echo Expected SQLSTATE 42501
SELECT * FROM training.tags;
\echo SQLSTATE :SQLSTATE
BEGIN;
UPDATE training.documents SET status='review' WHERE reg_no='D-001';
\echo SQLSTATE :SQLSTATE
ROLLBACK;
