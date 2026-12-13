from pathlib import Path
import argparse
import pandas as pd

BASE = Path(__file__).resolve().parent

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--minimum", type=int, default=100)
    args = parser.parse_args()
    df = pd.read_excel(BASE / "data.xlsx")
    df["Date"] = pd.to_datetime(df["Date"], errors="raise")
    filtered = df[df["Value"] > args.minimum].sort_values("Date")
    filtered.to_excel(BASE / "filtered_data.xlsx", index=False)
    print(f"Selected {len(filtered)} of {len(df)} records")

if __name__ == "__main__":
    main()
