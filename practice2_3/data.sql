INSERT INTO sources VALUES (1,'Source A','Report','active'),(2,'Source B','Survey','active'),(3,'Source C','Register','active'),(4,'Source D','Report','inactive'),(5,'Source E','Survey','active');
INSERT INTO indicators VALUES (1,'Workload','items',80),(2,'Delay','hours',12),(3,'Availability','percent',90),(4,'Requests','items',40),(5,'Processing time','minutes',30);
INSERT INTO observations VALUES (1,1,1,'2026-12-01',65),(2,2,1,'2026-12-02',85),(3,3,2,'2026-12-02',15),(4,4,3,'2026-12-03',72),(5,5,4,'2026-12-04',44),(6,1,5,'2026-12-05',23),(7,2,1,'2026-12-06',78);
INSERT INTO forecasts VALUES (1,1,'2026-12-07',76,'Mean'),(2,2,'2026-12-07',14,'Mean'),(3,3,'2026-12-07',75,'Mean'),(4,4,'2026-12-07',42,'Mean'),(5,5,'2026-12-07',25,'Mean');
