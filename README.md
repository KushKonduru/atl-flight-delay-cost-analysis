# Delta at ATL: Where Flight Delays Come From and What They Cost

> **Status: in progress.** Findings below are placeholders until the analysis is done.

**Summary:** Using ~[X]M U.S. flight records from the Bureau of Transportation Statistics (calendar year 2025), this project estimates how much delay costs Delta at Atlanta (ATL), how much of it Delta controls, and where schedule changes would help most.

## Key findings
1. [Finding about controllable share of delay + estimated cost]
2. [Finding about costliest hours / routes]
3. [Finding about how delays snowball through an aircraft's day]

![Dashboard screenshot](docs/dashboard.png)

**Links:** [Tableau dashboard](#) · [Recommendation deck (PDF)](docs/) · [Data quality log](docs/data_quality_log.md)

## Business question
Delta at ATL: where do delays come from, how much do they cost, how much of that is in Delta's control, and what should it change?

## Data
- **Source:** BTS [Reporting Carrier On-Time Performance (1987–present)](https://transtats.bts.gov/DatabaseInfo.asp?QO_VQ=EFD), monthly files for January–December 2025.
- **Grain:** one row per scheduled domestic flight by a reporting airline.
- **Scope:** all U.S. flights are loaded (each plane flies to other airports during its day); the analysis focuses on Delta (`DL`) flights into and out of ATL.
- Delta Connection flights operated by regional airlines (Endeavor `9E`, SkyWest `OO`, Republic `YX`) are reported under those airlines' codes and are not counted as `DL`.

## Method
```
BTS monthly files → Python (download) → DuckDB (SQL) → analysis → summary CSVs → Tableau → deck
```
- **Cost assumption:** delay minutes × **$98.41/min**, the Airlines for America 2025 average direct operating cost of aircraft block time for U.S. passenger airlines ([source](https://airlines.org/dataset/u-s-passenger-carrier-delay-costs/)). Not every minute of arrival delay is extra block time, so dollar figures are labeled *estimated cost*.
- **Delay causes:** BTS records causes only for flights arriving 15+ minutes late. "Controllable" = carrier + late-arriving aircraft; "less controllable" = National Airspace System (NAS), weather, security.
- **Tail tracking:** SQL window functions (`ROW_NUMBER`, `LAG`) follow each aircraft through its day by tail number to measure how delay passes from one leg to the next.

## How to run
```bash
py -m pip install -r requirements.txt
py scripts/01_download.py                # downloads 12 months into data/raw/
# if BTS blocks the script: download the zips in a browser, then
py scripts/01b_extract_zips.py
py scripts/00_peek_columns.py        # confirm column names
py scripts/run_sql.py sql/01_build.sql
py scripts/run_sql.py sql/02_quality.sql
py scripts/run_sql.py sql/03_analysis.sql
```

## Limitations
- Cost per minute is an industry average, not Delta's own cost.
- Cause codes cover only flights 15+ minutes late.
- Tail tracking groups legs by departure date, so overnight flights split across two days.
- Cancelled and diverted flights are counted separately and left out of delay-minute totals.
