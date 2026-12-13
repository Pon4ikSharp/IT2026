SELECT current_database(),current_user,version();
SELECT table_name FROM information_schema.tables WHERE table_schema='training' ORDER BY table_name;
SELECT 'departments' AS table_name, count(*) FROM training.departments
UNION ALL SELECT 'document_types',count(*) FROM training.document_types
UNION ALL SELECT 'documents',count(*) FROM training.documents
UNION ALL SELECT 'tags',count(*) FROM training.tags
UNION ALL SELECT 'document_tags',count(*) FROM training.document_tags;
SELECT d.reg_no,d.title,p.name AS department,t.name AS type,d.status
FROM training.documents d JOIN training.departments p USING(department_id)
JOIN training.document_types t USING(type_id) ORDER BY d.reg_no;
SELECT conname,contype FROM pg_constraint WHERE connamespace='training'::regnamespace ORDER BY conname;
