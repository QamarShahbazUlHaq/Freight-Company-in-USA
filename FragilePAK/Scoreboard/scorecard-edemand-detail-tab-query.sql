-- ============================================================================
-- Scorecard eDemand (Detailed) — row-level, trailing 14 days ending @SnapshotDate
-- Source: cache.Scorecard_EDemand + cache.Scorecard_FirstAvailable (FA Days) + cache.FC12regions
--
-- Grain = Tableau's rows pill on the eDemand (Detailed) tab:
--   (PPID, FC, Jobtype, Route, Driver Name, Delivery Window, ddate)
-- A single PPID legitimately appears as multiple rendered rows when any of these
-- differ (pickup vs delivery, FA reattempt, different delivery window, etc.).
--
-- FA Days is a scalar subquery to avoid the LEFT JOIN fan-out that was multiplying
-- row counts. If an order has multiple FA attempts, we take the smallest FA Days
-- (matches the "best attempt" semantics shown by Tableau).
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @from date = DATEADD(day, -14, @SnapshotDate);
DECLARE @to   date = @SnapshotDate;

SELECT DISTINCT
    ed.partnerprimaryorderid                                    AS partner_primary_order_id,
    ISNULL(ed.FC,              '')                              AS fc,
    ISNULL(ed.Jobtype,         '')                              AS jobtype,
    ISNULL(ed.ddate,           '1900-01-01')                    AS ddate,
    ISNULL(ed.Route,           '')                              AS route,
    ISNULL(ed.[Driver Name],   '')                              AS driver_name,
    ISNULL(ed.[Delivery Window], '')                            AS delivery_window,
    reg.Region                                                  AS region,
    ed.Deliveries                                               AS deliveries,
    ed.eDemand                                                  AS edemand,
    ed.Precall                                                  AS precall,
    ed.OFDscans                                                 AS ofd_scans,
    ed.ExpectedScans                                            AS expected_scans,
    (
        SELECT MIN(fa.[FA Days])
        FROM   cache.Scorecard_FirstAvailable fa
        WHERE  fa.partnerprimaryorderid = ed.partnerprimaryorderid
    )                                                           AS fa_days
FROM   cache.Scorecard_EDemand ed
LEFT JOIN cache.FC12regions reg
       ON reg.FC1 = ed.FC
WHERE  ed.ddate BETWEEN @from AND @to
  AND  ed.partnerprimaryorderid IS NOT NULL;
