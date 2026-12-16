-- Step 4: build one clean table from the 12 monthly BTS files.
-- Run: python scripts/run_sql.py sql/01_build.sql

CREATE OR REPLACE TABLE flights AS
SELECT
  CAST(FlightDate AS DATE)               AS FlightDate,
  Month, DayOfWeek,
  Reporting_Airline                      AS airline,
  NULLIF(TRIM(Tail_Number), '')          AS tail,
  Origin, Dest, Distance,
  -- CRSDepTime is hhmm (1405 = 2:05 PM, local time). Cast to a number in case
  -- DuckDB reads it as text like '0605'.
  TRY_CAST(CRSDepTime AS INTEGER)        AS CRSDepTime,
  TRY_CAST(CRSDepTime AS INTEGER) // 100 AS dep_hour,
  DepDelayMinutes, ArrDelayMinutes, ArrDel15,
  TaxiOut, TaxiIn,
  CAST(Cancelled AS INTEGER)             AS Cancelled,
  CancellationCode,
  CAST(Diverted AS INTEGER)              AS Diverted,
  CarrierDelay, WeatherDelay, NASDelay, SecurityDelay, LateAircraftDelay
FROM read_csv('data/raw/ontime_2025_*.csv', union_by_name = true);

-- Quick check: rows per month (expect roughly 550k-680k each).
SELECT Month, COUNT(*) AS flights
FROM flights
GROUP BY Month
ORDER BY Month;
