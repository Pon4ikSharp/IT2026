from pathlib import Path
import pandas as pd

programs = pd.DataFrame([
    (1, "Python basics", "Instructor A", "2026-09-01", "2026-09-20"),
    (2, "SQL basics", "Instructor B", "2026-10-01", "2026-10-25"),
    (3, "Data analysis", "Instructor C", "2026-11-01", "2026-11-22"),
    (4, "Excel processing", "Instructor D", "2026-12-01", "2026-12-20"),
    (5, "XML basics", "Instructor E", "2027-01-10", "2027-01-25"),
], columns=["Training_Program_ID", "Program_Name", "Instructor", "Start_Date", "End_Date"])
personnel = pd.DataFrame([
    (1, "Participant 01", "Lieutenant", 1, "2026-08-25"),
    (2, "Participant 02", "Sergeant", 1, "2026-08-28"),
    (3, "Participant 03", "Captain", 2, "2026-09-25"),
    (4, "Participant 04", "Lieutenant", 2, "2026-09-27"),
    (5, "Participant 05", "Sergeant", 2, "2026-09-28"),
    (6, "Participant 06", "Captain", 3, "2026-10-25"),
    (7, "Participant 07", "Lieutenant", 3, "2026-10-28"),
    (8, "Participant 08", "Sergeant", 4, "2026-11-26"),
    (9, "Participant 09", "Captain", 4, "2026-11-28"),
    (10, "Participant 10", "Lieutenant", 4, "2026-11-29"),
], columns=["ID", "Name", "Rank", "Training_Program_ID", "Date_Enrolled"])
for col in ["Start_Date", "End_Date"]:
    programs[col] = pd.to_datetime(programs[col])
personnel["Date_Enrolled"] = pd.to_datetime(personnel["Date_Enrolled"])
with pd.ExcelWriter(Path(__file__).with_name("training_data.xlsx")) as writer:
    programs.to_excel(writer, sheet_name="Training_Programs", index=False)
    personnel.to_excel(writer, sheet_name="Training_Personnel", index=False)
