-- psql: apply to the current training database only.
BEGIN;
REVOKE CONNECT, TEMPORARY ON DATABASE :"DBNAME" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"DBNAME" TO lab25_reader, lab25_auditor;
REVOKE ALL ON SCHEMA training FROM PUBLIC;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA training TO lab25_reader, lab25_auditor;
GRANT SELECT ON ALL TABLES IN SCHEMA training TO lab25_reader;
GRANT INSERT, UPDATE ON training.documents TO lab25_editor;
GRANT USAGE ON SEQUENCE training.documents_document_id_seq TO lab25_editor;
GRANT SELECT ON training.documents, training.document_types TO lab25_auditor;
ALTER DEFAULT PRIVILEGES IN SCHEMA training GRANT SELECT ON TABLES TO lab25_reader;
COMMIT;
