#!/bin/bash
# Same as run_nqr.command (the weekly run now always copies from last week's Monday first).
cd "$(dirname "$0")" || exit 1
.venv/bin/python -u Excel.py "$@"
