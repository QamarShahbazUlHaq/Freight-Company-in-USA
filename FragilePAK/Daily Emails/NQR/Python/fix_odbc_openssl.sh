#!/bin/bash
# Microsoft ODBC Driver 17 for SQL Server only works with OpenSSL 1.1 / 3.x and looks for it in
# <homebrew>/opt/openssl/lib. Homebrew now points "openssl" at OpenSSL 4, which the driver
# can't load ("OpenSSL library could not be loaded"). Point that link at openssl@3 instead.
# Safe to run any time; it does nothing when the link is already correct.
for P in /opt/homebrew /usr/local; do [ -d "$P/opt/msodbcsql17" ] && break; done
[ -d "$P/opt/msodbcsql17" ] || exit 0
[ -f "$P/opt/openssl/lib/libssl.3.dylib" ] && exit 0
[ -f "$P/opt/openssl@3/lib/libssl.3.dylib" ] || "$P/bin/brew" install openssl@3
ln -sfn "$(cd "$P/opt/openssl@3" && pwd -P)" "$P/opt/openssl" \
  && echo "Pointed $P/opt/openssl at OpenSSL 3 for the SQL Server ODBC driver"
