from pathlib import Path
import csv
import os
import getpass
import pandas as pd
import psycopg2
from psycopg2 import sql

BASE = Path(__file__).resolve().parent
DB = "practice2_5"
settings = {
    "host": os.getenv("PGHOST", "localhost"),
    "port": os.getenv("PGPORT", "5432"),
    "user": os.getenv("PGUSER", "postgres"),
}

def connect(database):
    return psycopg2.connect(dbname=database, **settings)

def main():
    try:
        admin = connect("postgres")
    except psycopg2.OperationalError as error:
        if "password" not in str(error).lower():
            raise
        settings["password"] = getpass.getpass("PostgreSQL password: ")
        admin = connect("postgres")
    admin.autocommit = True
    with admin.cursor() as cur:
        cur.execute("SELECT 1 FROM pg_database WHERE datname = %s", (DB,))
        if not cur.fetchone():
            cur.execute(sql.SQL("CREATE DATABASE {}").format(sql.Identifier(DB)))
    admin.close()

    excel = BASE / "data" / "training_data.xlsx"
    programs = pd.read_excel(excel, sheet_name="Training_Programs")
    personnel = pd.read_excel(excel, sheet_name="Training_Personnel")
    conn = connect(DB)
    try:
        with conn.cursor() as cur:
            cur.execute((BASE / "sql_scripts" / "01_schema.sql").read_text(encoding="utf-8"))
            for row in programs.itertuples(index=False, name=None):
                cur.execute("""
                    INSERT INTO Training_Programs VALUES (%s, %s, %s, %s, %s)
                    ON CONFLICT (Training_Program_ID) DO UPDATE SET
                    Program_Name = EXCLUDED.Program_Name,
                    Instructor = EXCLUDED.Instructor,
                    Start_Date = EXCLUDED.Start_Date, End_Date = EXCLUDED.End_Date
                """, (int(row[0]), row[1], row[2], row[3].date(), row[4].date()))
            for row in personnel.itertuples(index=False, name=None):
                cur.execute("""
                    INSERT INTO Training_Personnel VALUES (%s, %s, %s, %s, %s)
                    ON CONFLICT (ID) DO UPDATE SET
                    Name = EXCLUDED.Name, Rank = EXCLUDED.Rank,
                    Training_Program_ID = EXCLUDED.Training_Program_ID,
                    Date_Enrolled = EXCLUDED.Date_Enrolled
                """, (int(row[0]), row[1], row[2], int(row[3]), row[4].date()))
        conn.commit()
        queries = (BASE / "sql_scripts" / "02_queries.sql").read_text(encoding="utf-8")
        statements = [s.strip() for s in queries.split(";") if s.strip()]
        assert len(statements) == 20
        results = BASE / "results"
        results.mkdir(exist_ok=True)
        with conn.cursor() as cur:
            for number, statement in enumerate(statements, 1):
                cur.execute(statement)
                rows = cur.fetchall()
                with (results / f"query_{number:02}.csv").open("w", encoding="utf-8-sig", newline="") as f:
                    writer = csv.writer(f)
                    writer.writerow([d.name for d in cur.description])
                    writer.writerows(rows)
                print(f"Query {number:02}: {len(rows)} rows")
        conn.rollback()  # Undo the demonstration INSERT/UPDATE/DELETE.
    finally:
        conn.close()

if __name__ == "__main__":
    main()
