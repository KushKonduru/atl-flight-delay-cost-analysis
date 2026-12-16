# Data Quality Log

Record every check, the number it returned, and what you decided. Employers read this section closely: it shows you don't just trust the data.

## Load
| Date | Check | Result | Decision |
|---|---|---|---|
| | Months downloaded | /12 | |
| | Total rows loaded (`01_build.sql`) | | |
| | Rows per month look reasonable (~550k–680k) | | |
| | Date range (first/last date) | | |

## Quality checks (`02_quality.sql`)
| Check | Result | Decision |
|---|---|---|
| Cancelled flights | | Excluded from delay-minute totals; reported separately |
| Diverted flights | | Excluded from delay-minute totals; reported separately |
| Missing tail number | | Excluded from tail-tracking (Q5) only |
| Missing scheduled time | | |
| Arrival delay > 10 hours | | Kept (real events) unless clearly bad data |
| Cause columns add up to arrival delay (15+ min late flights) | / match | |
| Share of Delta-ATL delay minutes that have a cause recorded | % | Cause analysis covers only this share; state it on the slide |
| Duplicate tail departures | | |

## Decisions and assumptions
- Cost benchmark: $98.41/min (A4A, calendar 2025, block time). Applied to arrival-delay minutes and labeled "estimated cost".
- Delta = reporting airline `DL` only (regional Delta Connection airlines excluded unless noted).
-
