-- 01. All participants
SELECT * FROM Training_Personnel ORDER BY ID;
-- 02. All programs
SELECT * FROM Training_Programs ORDER BY Training_Program_ID;
-- 03. Names and ranks
SELECT Name, Rank FROM Training_Personnel ORDER BY Name;
-- 04. Filter by rank
SELECT * FROM Training_Personnel WHERE Rank = 'Lieutenant';
-- 05. Enrolled after October 1
SELECT Name, Date_Enrolled FROM Training_Personnel WHERE Date_Enrolled > '2026-10-01';
-- 06. Recent enrollments
SELECT * FROM Training_Personnel ORDER BY Date_Enrolled DESC LIMIT 3;
-- 07. Participant and program names
SELECT p.Name, t.Program_Name FROM Training_Personnel p
JOIN Training_Programs t USING (Training_Program_ID) ORDER BY p.ID;
-- 08. Participants in SQL basics
SELECT p.Name, p.Rank FROM Training_Personnel p
JOIN Training_Programs t USING (Training_Program_ID) WHERE t.Program_Name = 'SQL basics';
-- 09. Count participants
SELECT COUNT(*) AS total FROM Training_Personnel;
-- 10. Count by rank
SELECT Rank, COUNT(*) AS total FROM Training_Personnel GROUP BY Rank ORDER BY Rank;
-- 11. Count by program including empty programs
SELECT t.Program_Name, COUNT(p.ID) AS total FROM Training_Programs t
LEFT JOIN Training_Personnel p USING (Training_Program_ID)
GROUP BY t.Training_Program_ID, t.Program_Name ORDER BY total DESC, t.Program_Name;
-- 12. Programs with at least three participants
SELECT Training_Program_ID, COUNT(*) AS total FROM Training_Personnel
GROUP BY Training_Program_ID HAVING COUNT(*) >= 3;
-- 13. Program duration
SELECT Program_Name, End_Date - Start_Date + 1 AS duration_days FROM Training_Programs;
-- 14. Average program duration
SELECT ROUND(AVG(End_Date - Start_Date + 1), 2) AS avg_days FROM Training_Programs;
-- 15. Longest programs
SELECT Program_Name, End_Date - Start_Date + 1 AS duration_days FROM Training_Programs
WHERE End_Date - Start_Date = (SELECT MAX(End_Date - Start_Date) FROM Training_Programs);
-- 16. Programs without participants
SELECT Program_Name FROM Training_Programs t WHERE NOT EXISTS (
    SELECT 1 FROM Training_Personnel p WHERE p.Training_Program_ID = t.Training_Program_ID);
-- 17. Insert test participant
INSERT INTO Training_Personnel (ID, Name, Rank, Training_Program_ID, Date_Enrolled)
VALUES (100, 'Test participant', 'Sergeant', 5, '2026-12-10') RETURNING *;
-- 18. Update test participant
UPDATE Training_Personnel SET Rank = 'Lieutenant' WHERE ID = 100 RETURNING *;
-- 19. Update program name
UPDATE Training_Programs SET Program_Name = 'XML practice' WHERE Training_Program_ID = 5 RETURNING *;
-- 20. Delete test participant
DELETE FROM Training_Personnel WHERE ID = 100 RETURNING *;
