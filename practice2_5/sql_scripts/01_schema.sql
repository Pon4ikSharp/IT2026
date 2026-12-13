CREATE TABLE IF NOT EXISTS Training_Programs (
    Training_Program_ID INTEGER PRIMARY KEY,
    Program_Name VARCHAR(100) NOT NULL,
    Instructor VARCHAR(100) NOT NULL,
    Start_Date DATE NOT NULL,
    End_Date DATE NOT NULL CHECK (End_Date >= Start_Date)
);
CREATE TABLE IF NOT EXISTS Training_Personnel (
    ID INTEGER PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    Rank VARCHAR(50) NOT NULL,
    Training_Program_ID INTEGER NOT NULL REFERENCES Training_Programs(Training_Program_ID),
    Date_Enrolled DATE NOT NULL
);
