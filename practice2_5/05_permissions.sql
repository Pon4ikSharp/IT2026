SELECT r AS role,
has_database_privilege(r,current_database(),'CONNECT') AS connect,
has_schema_privilege(r,'training','USAGE') AS usage,
has_table_privilege(r,'training.documents','SELECT') AS select_documents,
has_table_privilege(r,'training.documents','INSERT') AS insert_documents,
has_table_privilege(r,'training.documents','UPDATE') AS update_documents,
has_table_privilege(r,'training.documents','DELETE') AS delete_documents,
has_table_privilege(r,'training.tags','SELECT') AS select_tags,
has_schema_privilege(r,'training','CREATE') AS create_table
FROM unnest(ARRAY['lab25_analyst','lab25_operator','lab25_auditor']) AS t(r);
SELECT pg_has_role('lab25_operator','lab25_reader','USAGE') AS operator_inherits_reader;
