"""Run every statement in a .sql file against flights.duckdb and print results.

Usage (always from the repo root):
    py scripts/run_sql.py sql/01_build.sql
"""
import pathlib
import sys
import time

import duckdb

if len(sys.argv) != 2:
    sys.exit("Usage: python scripts/run_sql.py path/to/file.sql")

sql_text = pathlib.Path(sys.argv[1]).read_text()
con = duckdb.connect("flights.duckdb")

# DuckDB's own parser splits the file, so semicolons inside comments
# or strings can't break a statement in half.
for stmt in con.extract_statements(sql_text):
    start = time.time()
    result = con.sql(stmt.query)
    if result is not None:
        result.show(max_rows=50)
    print(f"-- done in {time.time() - start:.1f}s\n")

con.close()
