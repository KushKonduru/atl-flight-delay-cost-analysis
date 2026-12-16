-- Step 6: analysis. Under each result, write one sentence in your notes:
-- what it shows, and why Delta would care.
-- Run: python scripts/run_sql.py sql/03_analysis.sql

-- Cost benchmark, kept in one place so it's easy to change.
-- Airlines for America: average direct cost of aircraft block time
-- (taxi + airborne) for U.S. passenger airlines, calendar 2025 = $98.41/min.
-- https://airlines.org/dataset/u-s-passenger-carrier-delay-costs/
SET VARIABLE cost_per_min = 98.41;


-- Q1. Delta vs. other airlines arriving at ATL
-- Note: Delta Connection flights are reported under the regional airline's
-- own code (9E Endeavor, OO SkyWest, YX Republic), not DL.
SELECT airline,
       COUNT(*)                         AS flights,
       ROUND(100.0 * AVG(ArrDel15), 1)  AS pct_late,
       ROUND(AVG(ArrDelayMinutes), 1)   AS avg_arr_delay,
       ROUND(100.0 * AVG(Cancelled), 2) AS pct_cancelled
FROM flights
WHERE Dest = 'ATL'
GROUP BY airline
HAVING COUNT(*) > 1000
ORDER BY flights DESC;


-- Q2. Delay causes for Delta at ATL (minutes and share of total)
-- Controllable = carrier + late aircraft. Less controllable = NAS, weather, security.
WITH causes AS (
  SELECT
    SUM(CarrierDelay)      AS carrier_min,
    SUM(LateAircraftDelay) AS late_aircraft_min,
    SUM(NASDelay)          AS nas_min,
    SUM(WeatherDelay)      AS weather_min,
    SUM(SecurityDelay)     AS security_min
  FROM flights
  WHERE airline = 'DL' AND (Origin = 'ATL' OR Dest = 'ATL')
    AND Cancelled = 0 AND Diverted = 0
)
SELECT *,
       ROUND(100.0 * (carrier_min + late_aircraft_min)
             / (carrier_min + late_aircraft_min + nas_min + weather_min + security_min), 1)
         AS pct_controllable
FROM causes;


-- Q3. Costliest Delta routes touching ATL (window function + cost estimate)
-- total cost ranks big routes high just because they have more flights,
-- so avg delay per flight is shown too.
SELECT Origin, Dest,
       COUNT(*)                                                         AS flights,
       SUM(ArrDelayMinutes)                                             AS delay_minutes,
       ROUND(AVG(ArrDelayMinutes), 1)                                   AS avg_delay_per_flight,
       ROUND(SUM(ArrDelayMinutes) * getvariable('cost_per_min') / 1e6, 2) AS est_cost_millions,
       RANK() OVER (ORDER BY SUM(ArrDelayMinutes) DESC)                 AS cost_rank,
       RANK() OVER (ORDER BY AVG(ArrDelayMinutes) DESC)                 AS per_flight_rank
FROM flights
WHERE airline = 'DL' AND (Origin = 'ATL' OR Dest = 'ATL')
  AND Cancelled = 0 AND Diverted = 0
GROUP BY Origin, Dest
HAVING COUNT(*) >= 300
ORDER BY cost_rank
LIMIT 20;


-- Q4. Delta departures from ATL: delay and taxi-out by scheduled hour
SELECT dep_hour,
       COUNT(*)                       AS flights,
       ROUND(AVG(DepDelayMinutes), 1) AS avg_dep_delay,
       ROUND(AVG(TaxiOut), 1)         AS avg_taxi_out
FROM flights
WHERE airline = 'DL' AND Origin = 'ATL' AND Cancelled = 0
GROUP BY dep_hour
ORDER BY dep_hour;


-- Q5. Delay snowball: follow each Delta plane through its day by tail number
-- connected = this leg starts where the plane's previous leg ended
-- (filters out gaps from cancellations or missing data).
WITH legs AS (
  SELECT tail, FlightDate, CRSDepTime, Origin, Dest, DepDelayMinutes,
         ROW_NUMBER() OVER w AS leg_of_day,
         LAG(ArrDelayMinutes) OVER w AS prev_arr_delay,
         LAG(Dest)            OVER w AS prev_dest
  FROM flights
  WHERE airline = 'DL' AND Cancelled = 0 AND tail IS NOT NULL
  WINDOW w AS (PARTITION BY tail, FlightDate ORDER BY CRSDepTime)
)
SELECT leg_of_day,
       COUNT(*)                                                          AS flights,
       ROUND(AVG(DepDelayMinutes), 1)                                    AS avg_dep_delay,
       ROUND(AVG(CASE WHEN prev_arr_delay >= 15 THEN 1.0 ELSE 0 END), 3) AS share_inherited_late
FROM legs
WHERE leg_of_day <= 6
  AND (leg_of_day = 1 OR Origin = prev_dest)
GROUP BY leg_of_day
ORDER BY leg_of_day;
