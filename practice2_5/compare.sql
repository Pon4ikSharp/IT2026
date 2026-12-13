SELECT 'departments', count(*), md5(coalesce(string_agg(row_to_json(t)::text, '|' ORDER BY department_id),'')) FROM training.departments t
UNION ALL SELECT 'document_types', count(*), md5(coalesce(string_agg(row_to_json(t)::text, '|' ORDER BY type_id),'')) FROM training.document_types t
UNION ALL SELECT 'documents', count(*), md5(coalesce(string_agg(row_to_json(t)::text, '|' ORDER BY document_id),'')) FROM training.documents t
UNION ALL SELECT 'tags', count(*), md5(coalesce(string_agg(row_to_json(t)::text, '|' ORDER BY tag_id),'')) FROM training.tags t
UNION ALL SELECT 'document_tags', count(*), md5(coalesce(string_agg(row_to_json(t)::text, '|' ORDER BY document_id,tag_id),'')) FROM training.document_tags t ORDER BY 1;
