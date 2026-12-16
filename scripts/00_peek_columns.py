"""Print the column names and types DuckDB sees in one BTS file.

Run this after downloading month 1 and before sql/01_build.sql, so you can
confirm the column names match what the build query expects.

Usage (from the repo root):
    py scripts/00_peek_columns.py
"""
import duckdb

FILE = "data/raw/ontime_2025_01.csv"
NEEDED = [
    "FlightDate", "Month", "DayOfWeek", "Reporting_Airline", "Tail_Number",
    "Origin", "Dest", "Distance", "CRSDepTime", "DepDelayMinutes",
    "ArrDelayMinutes", "ArrDel15", "TaxiOut", "TaxiIn", "Cancelled",
    "CancellationCode", "Diverted", "CarrierDelay", "WeatherDelay",
    "NASDelay", "SecurityDelay", "LateAircraftDelay",
]

cols = duckdb.sql(f"DESCRIBE SELECT * FROM read_csv('{FILE}')").fetchall()
types = {name: ctype for name, ctype, *_ in cols}
print(f"{len(types)} columns in {FILE}\n")

for name in NEEDED:
    status = types.get(name, "*** MISSING - check spelling in the header ***")
    print(f"{name:20s} {status}")
