BEGIN;
SET LOCAL search_path TO training, public;
INSERT INTO departments(name) VALUES ('Planning'),('Analytics'),('Support');
INSERT INTO document_types(name) VALUES ('Report'),('Memo'),('Request');
INSERT INTO documents(reg_no,title,created_on,department_id,type_id,status) VALUES
('D-001','Monthly summary','2026-12-01',1,1,'approved'),
('D-002','Training review','2026-12-02',2,1,'review'),
('D-003','Meeting note','2026-12-03',1,2,'approved'),
('D-004','Supply request','2026-12-04',3,3,'draft'),
('D-005','Process note','2026-12-05',2,2,'draft');
INSERT INTO tags(name) VALUES ('training'),('planning'),('review'),('support');
INSERT INTO document_tags VALUES (1,2),(1,3),(2,1),(2,3),(3,2),(4,4),(5,3);
COMMIT;
