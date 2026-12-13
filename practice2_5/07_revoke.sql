REVOKE UPDATE ON training.documents FROM lab25_editor;
SELECT has_table_privilege('lab25_operator','training.documents','UPDATE') AS expected_false;
