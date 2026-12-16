"""Download BTS Reporting Carrier On-Time Performance files for 2025.

Saves one CSV per month to data/raw/ontime_2025_MM.csv.
Safe to re-run: finished months are skipped, half-finished ones are redone.

Usage (from the repo root):
    py scripts/01_download.py
"""
import io
import pathlib
import time
import zipfile

import requests

YEAR = 2025
URL = ("https://transtats.bts.gov/PREZIP/"
       "On_Time_Reporting_Carrier_On_Time_Performance_1987_present_{y}_{m}.zip")

# BTS sometimes drops connections from scripts, so identify as a normal browser.
HEADERS = {
    "User-Agent": ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                   "AppleWebKit/537.36 (KHTML, like Gecko) "
                   "Chrome/131.0 Safari/537.36"),
}

out = pathlib.Path("data/raw")
out.mkdir(parents=True, exist_ok=True)

session = requests.Session()
session.headers.update(HEADERS)

for m in range(1, 13):
    target = out / f"ontime_{YEAR}_{m:02d}.csv"
    if target.exists():
        print(f"Month {m:02d}: already downloaded, skipping")
        continue

    url = URL.format(y=YEAR, m=m)  # BTS uses 1, 2, ... 12 (no leading zero)
    for attempt in range(1, 4):
        try:
            print(f"Month {m:02d}: downloading (attempt {attempt})...")
            r = session.get(url, timeout=300)
            r.raise_for_status()
            break
        except requests.RequestException as e:
            print(f"  failed: {e}")
            if attempt == 3:
                raise SystemExit(
                    f"Could not download month {m}. Download the zips in your browser, "
                    f"then run: py scripts/01b_extract_zips.py")
            time.sleep(10)

    with zipfile.ZipFile(io.BytesIO(r.content)) as z:
        csv_name = [n for n in z.namelist() if n.lower().endswith(".csv")][0]
        # Write to a temp file first, then rename, so a crash never leaves
        # a half-written CSV that the next run would think is finished.
        tmp = target.with_suffix(".part")
        tmp.write_bytes(z.read(csv_name))
        tmp.rename(target)

    size_mb = target.stat().st_size / 1e6
    print(f"Month {m:02d}: saved {target} ({size_mb:.0f} MB)")
    time.sleep(2)  # short pause between months, to be polite to the server

print("All months done.")
