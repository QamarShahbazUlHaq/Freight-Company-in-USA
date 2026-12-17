"""
sql_bench_agent.py - runs SQL benchmark/comparison jobs for the SQL_OPTIMIZED work.

Start it with sql_bench.command (double-click). It watches
    NQR/SQL_OPTIMIZED/_compare/jobs/*.json
and for each job runs the listed scripts against SQL Server, saving timings, full
results and (optionally) execution plans to
    NQR/SQL_OPTIMIZED/_compare/results/<job id>/

Safety: only .sql files inside NQR/sql or NQR/SQL_OPTIMIZED can be run. It never
changes any file outside NQR/SQL_OPTIMIZED/_compare. Stops when
_compare/STOP exists or after 4 hours without jobs.

Job file format:
{"id": "j001", "as_of": "2026-11-09T09:00:00", "plan": false,
 "tasks": [{"name": "Eshipping_NQR", "files": {"orig": "sql/Eshipping_NQR.sql",
                                              "opt": "SQL_OPTIMIZED/Eshipping_NQR.sql"}}]}
"""
import datetime as dt
import decimal
import gzip
import json
import os
import re
import sys
import time
import traceback
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
VENV_PY = HERE / ".venv" / "bin" / "python"
if VENV_PY.exists() and Path(sys.prefix).resolve() != VENV_PY.parent.parent.resolve() \
        and not os.environ.get("NQR_NO_REEXEC"):
    os.environ["NQR_NO_REEXEC"] = "1"
    os.execv(str(VENV_PY), [str(VENV_PY), "-u", str(Path(__file__).resolve()), *sys.argv[1:]])

sys.path.insert(0, str(HERE))
import AefasNQRQuery  # noqa: E402  (connection + OpenSSL repair)

NQR = HERE.parent
ALLOWED = [(NQR / "sql").resolve(), (NQR / "SQL_OPTIMIZED").resolve()]
BASE = NQR / "SQL_OPTIMIZED" / "_compare"
JOBS, RESULTS = BASE / "jobs", BASE / "results"
GETDATE_RE = re.compile(r"\bGETDATE\s*\(\s*\)", re.IGNORECASE)
SHOWPLAN_COL = "Microsoft SQL Server 2005 XML Showplan"


def read_sql(path: Path) -> str:
    b = path.read_bytes()
    if b[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return b.decode("utf-16")
    for enc in ("utf-8-sig", "cp1252", "latin-1"):
        try:
            return b.decode(enc)
        except UnicodeDecodeError:
            pass
    return b.decode("latin-1", errors="replace")


def ser(v):
    if v is None:
        return None
    if isinstance(v, bool):
        return ["bool", v]
    if isinstance(v, int):
        return ["int", v]
    if isinstance(v, float):
        return ["float", repr(v)]
    if isinstance(v, decimal.Decimal):
        return ["dec", str(v)]
    if isinstance(v, dt.datetime):
        return ["dt", v.isoformat()]
    if isinstance(v, dt.date):
        return ["date", v.isoformat()]
    if isinstance(v, dt.time):
        return ["time", v.isoformat()]
    if isinstance(v, (bytes, bytearray)):
        return ["bytes", bytes(v).hex()]
    if isinstance(v, uuid.UUID):
        return ["uuid", str(v)]
    return ["str", str(v)]


def run_script(sql: str, want_plan: bool):
    if want_plan:
        sql = "SET STATISTICS XML ON;\n" + sql
    cnxn = AefasNQRQuery.get_connection()
    plans, data, cols, messages = [], None, None, []
    t0 = time.perf_counter()
    try:
        cur = cnxn.cursor()
        cur.execute(sql)
        while True:
            try:
                messages += [m[1] for m in (cur.messages or [])]
            except Exception:
                pass
            if cur.description is not None:
                names = [d[0] for d in cur.description]
                rows = cur.fetchall()
                if len(names) == 1 and names[0] == SHOWPLAN_COL:
                    plans += [r[0] for r in rows]
                elif data is None:
                    cols, data = names, rows
            if not cur.nextset():
                break
        elapsed = time.perf_counter() - t0
    finally:
        cnxn.close()
    return elapsed, cols, data, plans, messages


def safe_path(rel: str) -> Path:
    p = (NQR / rel).resolve()
    if p.suffix.lower() != ".sql" or not any(str(p).startswith(str(a) + os.sep) for a in ALLOWED):
        raise ValueError(f"not allowed: {rel}")
    return p


def do_job(job_file: Path):
    job = json.loads(job_file.read_text())
    out = RESULTS / job["id"]
    out.mkdir(parents=True, exist_ok=True)
    as_of = dt.datetime.fromisoformat(job["as_of"]) if job.get("as_of") else None
    summary = []
    for task in job["tasks"]:
        for label, rel in task["files"].items():
            rec = {"name": task["name"], "label": label, "file": rel}
            try:
                sql = read_sql(safe_path(rel))
                if as_of:
                    sql = GETDATE_RE.sub(f"CAST('{as_of:%Y-%m-%dT%H:%M:%S}' AS DATETIME)", sql)
                elapsed, cols, data, plans, msgs = run_script(sql, bool(job.get("plan")))
                rec.update(seconds=round(elapsed, 2), rows=len(data or []), cols=len(cols or []))
                with gzip.open(out / f"{task['name']}__{label}.json.gz", "wt") as f:
                    json.dump({"cols": cols, "rows": [[ser(v) for v in r] for r in (data or [])]}, f)
                if plans:
                    with gzip.open(out / f"{task['name']}__{label}.plans.xml.gz", "wt") as f:
                        f.write("\n<!--PLAN-SEPARATOR-->\n".join(plans))
                if msgs:
                    rec["messages"] = msgs[:20]
            except Exception as e:
                rec["error"] = f"{type(e).__name__}: {e}"
                rec["trace"] = traceback.format_exc()[-1500:]
            summary.append(rec)
            print(f"  {task['name']:<28} {label:<5} {rec.get('seconds', '-'):>8}s  rows={rec.get('rows', '-')}"
                  + (f"  ERROR {rec['error'][:200]}" if "error" in rec else ""), flush=True)
            (out / "summary.json").write_text(json.dumps(summary, indent=1))
    (out / "DONE").write_text(dt.datetime.now().isoformat())
    job_file.rename(job_file.with_suffix(".processed"))


def main():
    JOBS.mkdir(parents=True, exist_ok=True)
    RESULTS.mkdir(parents=True, exist_ok=True)
    (BASE / "AGENT_RUNNING").write_text(f"{os.getpid()} {dt.datetime.now().isoformat()}")
    AefasNQRQuery.ensure_odbc_openssl()
    print("SQL bench agent running. Leave this window open. (Close it, or create _compare/STOP, to stop.)")
    last = time.time()
    try:
        while not (BASE / "STOP").exists() and time.time() - last < 4 * 3600:
            jobs = sorted(JOBS.glob("*.json"))
            if not jobs:
                (BASE / "AGENT_HEARTBEAT").write_text(dt.datetime.now().isoformat())
                time.sleep(3)
                continue
            for jf in jobs:
                print(f"{dt.datetime.now():%H:%M:%S} job {jf.stem}", flush=True)
                try:
                    do_job(jf)
                except Exception as e:
                    print("  job failed:", e, flush=True)
                    jf.rename(jf.with_suffix(".failed"))
                last = time.time()
    finally:
        try:
            (BASE / "AGENT_RUNNING").unlink()
        except OSError:
            pass
    print("agent stopped")


if __name__ == "__main__":
    main()
