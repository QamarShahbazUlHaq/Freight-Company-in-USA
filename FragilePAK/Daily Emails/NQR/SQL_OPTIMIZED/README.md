# SQL_OPTIMIZED — faster versions of the NQR / Orders scripts

Same 36 file names as `../sql`. Run the weekly report against this folder with:

    python Excel.py --sql-dir ../SQL_OPTIMIZED

(nothing else in Excel.py needs to change; `../sql` is untouched and still the default).

## What changed

**18 `*_Orders.sql` — rewritten for speed, same query logic**
The originals worked out "first onboard scan" and "confirmed delivery" for *every order in the
database* (11.6 M orders, 8.8 M scan events) and then kept the few thousand they needed — about
50 s of server CPU and 1.7–2.9 GB of memory per script. The optimized scripts:
1. find this report's orders using the script's own FROM/WHERE (copied word for word),
2. copy only those orders' rows (orders, headers, address points, references, scan events) into
   small indexed temp tables,
3. run the original main query unchanged, pointed at those temp tables.
Design and Surya also had three joins (ETA ×2, OrderNotes) that no column used; they only
duplicated rows before GROUP BY, so they were removed (all aggregates there are MAX/MIN/COUNT DISTINCT/COUNT>0).

**Cornerstone_NQR / Rocket_NQR** — added the `#Notes` index the other 16 NQR scripts already had
(comment "--- Indexes here:" had nothing under it). Cornerstone: ~18 s → ~2 s.

**Other 16 `*_NQR.sql`** — unchanged copies (one comment line added). They already run in ~1 s on
the server; a deeper rewrite was tested and did not help (it made FragilePak_NQR much slower).

## Verified (9 Nov 2026, all 36 scripts, optimized run first then original, same "as-of" Monday)
- 35/36 identical output (same columns, same rows, same values).
- The one difference (Crate_NQR, 1 cell) is in an *unchanged* script — see "First Availble (CP)" below.
- Server CPU, 18 Orders scripts: ~710 s → ~80 s; memory per script 1.7–2.9 GB → 12–264 MB.
- Wall-clock for all 36 on a quiet evening: ~190 s → ~100 s. The gain is bigger when the
  server is busy (Monday mornings), because the originals queue for large memory grants.

## Things worth knowing (true for the original scripts too)
- **"First Availble (CP)"** uses `SELECT TOP 1 ... FROM #Notes ... notecode='CP'` with no ORDER BY.
  When an order has more than one CP note, SQL Server may return either one — even the original
  script run twice gives different answers (measured: earliest note 56×, latest 2×). Adding
  `ORDER BY n.NoteDate` would make it consistent; not done, because it changes behaviour.
- **Row order:** Orders scripts sort by `Headers.DateAdded DESC`; orders with the same DateAdded
  can come back in any order (original or optimized).
- **Connection reuse:** the ODBC driver keeps one SQL session open between scripts, so temp tables
  from one script still exist when the next starts. The optimized scripts give their temp tables
  per-script names (`#opt_..._<Script>`) so they can never clash.

`_compare/` holds the benchmark/comparison results (contains report data) — safe to delete.
