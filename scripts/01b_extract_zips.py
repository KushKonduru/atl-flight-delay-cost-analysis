"""Pull the CSV out of each BTS zip you downloaded in your browser.

Looks in your Downloads folder for files named like
On_Time_Reporting_Carrier_On_Time_Performance_1987_present_2025_1.zip
and saves each CSV as data/raw/ontime_2025_01.csv, ontime_2025_02.csv, ...

Usage (from the repo root):
    py scripts/01b_extract_zips.py
"""
import pathlib
import re
import zipfile

DOWNLOADS = pathlib.Path.home() / "Downloads"
out = pathlib.Path("data/raw")
out.mkdir(parents=True, exist_ok=True)

pattern = re.compile(r"_(\d{4})_(\d{1,2})(?: \(\d+\))?\.zip$")
found = sorted(DOWNLOADS.glob("On_Time_Reporting_Carrier_On_Time_Performance*.zip"))
if not found:
    raise SystemExit(f"No BTS zip files found in {DOWNLOADS}")

for zpath in found:
    match = pattern.search(zpath.name)
    if not match:
        print(f"Skipping {zpath.name}: can't tell which month it is")
        continue
    year, month = match.group(1), int(match.group(2))
    target = out / f"ontime_{year}_{month:02d}.csv"
    if target.exists():
        print(f"{target.name}: already there, skipping")
        continue
    with zipfile.ZipFile(zpath) as z:
        csv_name = [n for n in z.namelist() if n.lower().endswith(".csv")][0]
        tmp = target.with_suffix(".part")
        tmp.write_bytes(z.read(csv_name))
        tmp.rename(target)
    print(f"{target.name}: saved ({target.stat().st_size / 1e6:.0f} MB)")

have = sorted(p.name for p in out.glob("ontime_*.csv"))
print(f"\n{len(have)} of 12 months in data/raw")
