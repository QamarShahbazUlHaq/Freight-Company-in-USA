#!/bin/bash
# One-time setup for running the NQR Python scripts on macOS.
# Double-click "setup_mac.command" or run:  bash setup_mac.sh
cd "$(dirname "$0")" || exit 1
LOG="logs/setup_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs
exec > >(tee "$LOG") 2>&1

echo "== 1. Homebrew =="
load_brew() { for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && return 0; done; return 1; }
load_brew
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is not installed - installing it now with the official installer from brew.sh."
  echo "It will ask for your Mac login password (nothing shows while you type) and to press RETURN."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  load_brew
  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew installation did not finish - see the messages above."; exit 1
  fi
  # make 'brew' available in new Terminal windows too (what the Homebrew installer recommends)
  LINE="eval \"\$($(brew --prefix)/bin/brew shellenv)\""
  grep -qsF "$LINE" ~/.zprofile || echo "$LINE" >> ~/.zprofile
fi
brew --version | head -1

echo "== 2. Microsoft ODBC driver for SQL Server =="
brew list unixodbc >/dev/null 2>&1 || brew install unixodbc
if ! brew list msodbcsql17 >/dev/null 2>&1 && ! brew list msodbcsql18 >/dev/null 2>&1; then
  brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release
  # Newer Homebrew only installs from third-party taps you trust: trust just this one
  # Microsoft driver formula (not the whole tap).
  echo "Trusting Microsoft's ODBC driver formula: microsoft/mssql-release/msodbcsql17"
  brew trust --formula microsoft/mssql-release/msodbcsql17 2>/dev/null || true
  # Homebrew will ask you to accept Microsoft's licence for the driver (type YES).
  brew install msodbcsql17
fi
bash ./fix_odbc_openssl.sh

echo "== 3. Python environment (.venv in the Python folder) =="
brew list python@3.12 >/dev/null 2>&1 || brew install python@3.12
PY="$(brew --prefix python@3.12)/bin/python3.12"
"$PY" --version
[ -d .venv ] || "$PY" -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt

echo "== 4. Checks =="
.venv/bin/python -c "import openpyxl, xlwings, pyodbc; print('openpyxl', openpyxl.__version__, '| xlwings', xlwings.__version__, '| pyodbc', pyodbc.version); print('ODBC drivers:', pyodbc.drivers())"
if [ -d "/Applications/Microsoft Excel.app" ]; then echo "Microsoft Excel: found"; else echo "WARNING: Microsoft Excel not found in /Applications"; fi
echo "Testing SQL Server connection (needs the office network / VPN)..."
.venv/bin/python AefasNQRQuery.py || echo "SQL connection test FAILED - see message above"
echo "SETUP FINISHED"
