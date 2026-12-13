import sqlite3
from pathlib import Path

BASE = Path(__file__).resolve().parent
DB = BASE / "database.db"

def connect():
    conn = sqlite3.connect(DB)
    conn.execute("PRAGMA foreign_keys=ON")
    return conn

def init_db():
    with connect() as conn:
        if conn.execute("SELECT name FROM sqlite_master WHERE type='table' AND name='sources'").fetchone() is None:
            conn.executescript((BASE / "schema.sql").read_text(encoding="utf-8"))
            conn.executescript((BASE / "data.sql").read_text(encoding="utf-8"))

def search(query):
    with connect() as conn:
        return conn.execute("SELECT source_id,name,category,status FROM sources WHERE name LIKE ? ORDER BY source_id", ("%" + query + "%",)).fetchall()

def alarm(value, threshold, lower_is_bad=False):
    exceeded = value < threshold if lower_is_bad else value > threshold
    return "WARNING" if exceeded else "OK"

def forecast_rows():
    with connect() as conn:
        rows = conn.execute("SELECT i.name,f.predicted_value,i.threshold,i.unit FROM forecasts f JOIN indicators i ON i.indicator_id=f.indicator_id ORDER BY f.forecast_id").fetchall()
    return [(name,value,threshold,unit,alarm(value,threshold,name=="Availability")) for name,value,threshold,unit in rows]

if __name__ == "__main__":
    init_db()
    with connect() as conn:
        print("SQLite connected:", conn.execute("SELECT sqlite_version()").fetchone()[0])
        print("Integrity:", conn.execute("PRAGMA integrity_check").fetchone()[0])
        print("Foreign key errors:", conn.execute("PRAGMA foreign_key_check").fetchall())
    print("Search:", search("Source A"))
    for row in forecast_rows():
        print(row)
