#!/bin/bash
# Double-click: weekly NQR run. Builds THIS week's Monday folder from LAST week's Monday
# (e.g. run on Thu 29 Oct -> 20261019 -> 20261026; an existing 20261026 is replaced).
# Log: Python/logs/
cd "$(dirname "$0")" || exit 1
.venv/bin/python -u Excel.py "$@"
