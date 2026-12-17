#!/bin/bash
# Full test on ALL workbooks in a separate test folder: NQR/_mac_test (real folders untouched)
cd "$(dirname "$0")" || exit 1
mkdir -p "../_mac_test/20261026/formulas"
cp -p ../20261026/formulas/*.xlsx "../_mac_test/20261026/formulas/"
.venv/bin/python -u Excel.py --base-dir ../_mac_test --sql-dir ../sql --date 20261102 \
    --steps prepare,populate,finalize,xlsb --log-name test_all_files
