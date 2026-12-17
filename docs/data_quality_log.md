# Data Quality Log

Every check run on the data, the number it returned, and what I decided. Checks run with `sql/02_quality.sql` on Dec 17, 2026.

## Load
| Check | Result | Decision |
|---|---|---|
| Months downloaded | 12 / 12 (Jan–Dec 2025) | Complete year |
| Total rows loaded | 7,001,619 | |
| Rows per month | 504,884 (Feb) to 631,428 (Jul) | Matches normal seasonal pattern: short February, summer peak. No month missing or truncated |
| Date range | 2025-01-01 to 2025-12-31 | Complete |
| Scheduled time (`CRSDepTime`) stored as text (e.g. "0605") | Found when inspecting columns | Converted to a number in `01_build.sql` so the hour of day can be calculated |

## Quality checks: all U.S. flights
| Check | Result | Decision |
|---|---|---|
| Cancelled flights | 102,876 (1.47%) | Excluded from delay-minute totals (no arrival time); reported separately |
| Diverted flights | 19,258 (0.28%) | Excluded from delay-minute totals; reported separately |
| Missing tail number | 12,501 (0.18%) | Excluded from tail-number tracking (Q5) only |
| Missing scheduled time | 0 | No action needed |
| Arrival delay over 10 hours | 10,123 (0.14%) | Kept: real events (weather, mechanical), not data errors |
| Duplicate tail departures (same plane, date and scheduled time) | 786 cases (about 0.01% of flights) | Kept: likely reporting errors, too few to affect results. Tail-number tracking (Q5) only follows legs that connect (each leg starts where the last one ended), which limits their effect |

## Quality checks: Delta at ATL (analysis focus)
| Check | Result | Decision |
|---|---|---|
| Delta flights into or out of ATL | 474,379 (6.8% of all U.S. flights) | Large enough for reliable route- and hour-level results |
| Cancelled | 6,213 (1.31%) | Reported separately |
| Diverted | 1,314 (0.28%) | Reported separately |
| Missing tail number | 0 | Every Delta ATL flight can be tracked by aircraft |

## Delay cause checks
| Check | Result | Decision |
|---|---|---|
| Late flights (15+ min) where the 5 causes add up to total arrival delay | 1,534,624 of 1,534,638 (99.999%) | Cause data is reliable; the 14 mismatches are too few to matter |
| Late flights with no cause recorded | 0 | No action needed |
| Share of Delta-ATL delay minutes with a cause recorded | 93.9% (6,515,909 of 6,941,670 min) | Cause breakdown covers 93.9% of delay. The other 6.1% is on flights under 15 min late, where BTS records no cause. Stated on the causes slide |

## Decisions and assumptions
- **Cost benchmark:** $98.41 per minute (Airlines for America, calendar 2025, average direct cost of aircraft block time). Applied to arrival-delay minutes and labeled "estimated cost", since not every delay minute is extra block time.
- **Delta = reporting airline `DL` only.** Delta Connection flights run by regional airlines (9E Endeavor, OO SkyWest, YX Republic) are reported under their own codes and are not included.
- **Controllable delay** = carrier + late-arriving aircraft. **Less controllable** = National Airspace System (NAS), weather, security.
- **Excluded from delay totals:** cancelled and diverted flights (no valid arrival delay). Counted separately.