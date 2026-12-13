from pathlib import Path
import pandas as pd

base = Path(__file__).resolve().parent
data = pd.DataFrame({
    "Date": pd.date_range("2026-11-15", periods=12, freq="D"),
    "Department": ["A", "B", "C"] * 4,
    "Value": [65, 120, 95, 140, 82, 110, 150, 100, 130, 75, 115, 90]
})
data.to_excel(base / "data.xlsx", index=False)
