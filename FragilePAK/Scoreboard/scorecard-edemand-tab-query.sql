-- ============================================================================
-- Scorecard eDemand tab — one row per FC per ISO week (Mon-Sun).
-- Tableau defines "Summary %" as AVG(%eDemand, %OFD). We follow that for the score.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

-- eDemand thresholds (Tableau parameters 7-10)
DECLARE @e_bronze decimal(9,6) = 0.90;
DECLARE @e_silver decimal(9,6) = 0.92;
DECLARE @e_gold   decimal(9,6) = 0.96;
DECLARE @e_plat   decimal(9,6) = 0.98;

;WITH ed_rows AS (
    SELECT DISTINCT
           FC                                           AS fc1,
           partnerprimaryorderid,
           Jobtype,
           Deliveries,
           eDemand,
           OFDscans,
           ExpectedScans,
           Precall
    FROM   cache.Scorecard_EDemand
    WHERE  ddate BETWEEN @WeekStartingDate AND @WeekEndingDate
),
agg AS (
    SELECT
        fc1,
        SUM(ISNULL(Deliveries, 0))                                                   AS delivery_cnt,
        SUM(ISNULL(eDemand, 0))                                                      AS edemand_cnt,
        SUM(CASE WHEN Jobtype = 'PICKUP' THEN 0 ELSE ISNULL(OFDscans, 0) END)         AS ofd_scans,
        SUM(CASE WHEN Jobtype = 'PICKUP' THEN 0 ELSE ISNULL(ExpectedScans, 0) END)    AS expected_scans,
        SUM(ISNULL(Precall, 0))                                                      AS precall
    FROM ed_rows
    GROUP BY fc1
)
SELECT
    @WeekStartingDate                                                                 AS week_starting_date,
    @WeekEndingDate                                                                   AS week_ending_date,
    a.fc1                                                                             AS fc1,
    reg.Region                                                                        AS region,
    a.delivery_cnt                                                                    AS delivery_cnt,
    a.edemand_cnt                                                                     AS edemand_cnt,
    CASE WHEN a.delivery_cnt = 0 THEN 0
         ELSE CAST(a.edemand_cnt * 1.0 / a.delivery_cnt AS decimal(9,6))
    END                                                                               AS pct_edemand,
    a.ofd_scans                                                                       AS ofd_scans,
    a.expected_scans                                                                  AS expected_scans,
    CASE WHEN a.expected_scans = 0 THEN 1
         ELSE CAST(a.ofd_scans * 1.0 / a.expected_scans AS decimal(9,6))
    END                                                                               AS pct_ofd,
    a.precall                                                                         AS precall,
    CASE WHEN a.delivery_cnt = 0 THEN 0
         ELSE CAST(a.precall * 1.0 / a.delivery_cnt AS decimal(9,6))
    END                                                                               AS precall_pct,
    CAST(
        ((CASE WHEN a.delivery_cnt = 0 THEN 0 ELSE a.edemand_cnt * 1.0 / a.delivery_cnt END)
       + (CASE WHEN a.expected_scans = 0 THEN 0 ELSE a.ofd_scans * 1.0 / a.expected_scans END))
        / 2.0
    AS decimal(9,6))                                                                  AS summary_pct,
    CASE WHEN a.delivery_cnt = 0 THEN NULL
         ELSE CAST(a.edemand_cnt / (a.delivery_cnt / 1000.0) AS decimal(12,4))
    END                                                                               AS edemand_per_thousand,
    CASE
        WHEN a.delivery_cnt = 0 AND a.expected_scans = 0 THEN NULL
        WHEN (
            ((CASE WHEN a.delivery_cnt = 0 THEN 0 ELSE a.edemand_cnt * 1.0 / a.delivery_cnt END)
           + (CASE WHEN a.expected_scans = 0 THEN 0 ELSE a.ofd_scans * 1.0 / a.expected_scans END))
            / 2.0
        ) >= @e_plat   THEN 5
        WHEN (
            ((CASE WHEN a.delivery_cnt = 0 THEN 0 ELSE a.edemand_cnt * 1.0 / a.delivery_cnt END)
           + (CASE WHEN a.expected_scans = 0 THEN 0 ELSE a.ofd_scans * 1.0 / a.expected_scans END))
            / 2.0
        ) >= @e_gold   THEN 4
        WHEN (
            ((CASE WHEN a.delivery_cnt = 0 THEN 0 ELSE a.edemand_cnt * 1.0 / a.delivery_cnt END)
           + (CASE WHEN a.expected_scans = 0 THEN 0 ELSE a.ofd_scans * 1.0 / a.expected_scans END))
            / 2.0
        ) >= @e_silver THEN 3
        WHEN (
            ((CASE WHEN a.delivery_cnt = 0 THEN 0 ELSE a.edemand_cnt * 1.0 / a.delivery_cnt END)
           + (CASE WHEN a.expected_scans = 0 THEN 0 ELSE a.ofd_scans * 1.0 / a.expected_scans END))
            / 2.0
        ) >= @e_bronze THEN 2
        ELSE 1
    END                                                                               AS edemand_score
FROM agg a
LEFT JOIN cache.FC12regions reg ON reg.FC1 = a.fc1;
