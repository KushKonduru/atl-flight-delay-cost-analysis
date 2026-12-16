-- Step 5: data quality checks. Copy each result into docs/data_quality_log.md.
-- Run: python scripts/run_sql.py sql/02_quality.sql

-- 1. Overall counts and red flags
SELECT
  COUNT(*)                                                AS total_flights,
  SUM(Cancelled)                                          AS cancelled,
  SUM(Diverted)                                           AS diverted,
  SUM(CASE WHEN tail IS NULL THEN 1 ELSE 0 END)           AS missing_tail,
  SUM(CASE WHEN CRSDepTime IS NULL THEN 1 ELSE 0 END)     AS missing_sched_time,
  SUM(CASE WHEN ArrDelayMinutes > 600 THEN 1 ELSE 0 END)  AS delay_over_10h,
  MIN(FlightDate)                                         AS first_date,
  MAX(FlightDate)                                         AS last_date
FROM flights;

-- 2. Same counts for the slice the project is about: Delta at ATL
SELECT
  COUNT(*)                                      AS dl_atl_flights,
  SUM(Cancelled)                                AS cancelled,
  SUM(Diverted)                                 AS diverted,
  SUM(CASE WHEN tail IS NULL THEN 1 ELSE 0 END) AS missing_tail
FROM flights
WHERE airline = 'DL' AND (Origin = 'ATL' OR Dest = 'ATL');

-- 3. Reconciliation: do the 5 causes add up to total arrival delay?
--    Causes are only filled in for flights arriving 15+ minutes late.
SELECT
  COUNT(*) AS late_flights,
  SUM(CASE WHEN ABS(ArrDelayMinutes - (COALESCE(CarrierDelay,0) + COALESCE(WeatherDelay,0)
        + COALESCE(NASDelay,0) + COALESCE(SecurityDelay,0) + COALESCE(LateAircraftDelay,0))) <= 1
      THEN 1 ELSE 0 END) AS causes_match,
  SUM(CASE WHEN CarrierDelay IS NULL THEN 1 ELSE 0 END) AS causes_missing
FROM flights
WHERE ArrDel15 = 1 AND Cancelled = 0 AND Diverted = 0;

-- 4. How much of all arrival-delay minutes do the cause columns explain?
--    (Delay on flights under 15 min late has no cause recorded.)
SELECT
  SUM(ArrDelayMinutes)                                          AS all_arr_delay_min,
  SUM(CASE WHEN ArrDel15 = 1 THEN ArrDelayMinutes ELSE 0 END)   AS delay_min_on_15plus_flights,
  ROUND(100.0 * SUM(CASE WHEN ArrDel15 = 1 THEN ArrDelayMinutes ELSE 0 END)
        / SUM(ArrDelayMinutes), 1)                              AS pct_with_cause
FROM flights
WHERE airline = 'DL' AND (Origin = 'ATL' OR Dest = 'ATL')
  AND Cancelled = 0 AND Diverted = 0;

-- 5. Duplicate check: the same plane should not depart twice at the same scheduled time
SELECT COUNT(*) AS duplicate_tail_departures
FROM (
  SELECT tail, FlightDate, CRSDepTime
  FROM flights
  WHERE tail IS NOT NULL AND Cancelled = 0
  GROUP BY tail, FlightDate, CRSDepTime
  HAVING COUNT(*) > 1
);
