#!/bin/bash
# Double-click: starts the SQL benchmark helper used to build and verify NQR/SQL_OPTIMIZED.
# Leave the window open while the comparison runs. Close it to stop.
cd "$(dirname "$0")" || exit 1
.venv/bin/python -u sql_bench_agent.py
