-- ============================================================================
-- Scorecard LF tab — one row per FC per ISO week (Mon-Sun) ending @WeekStartingDate + 6.
-- @WeekStartingDate (date) — Monday of the target week, bound by the caller.
-- week_ending_date = MIN(Sunday of that week, today) — today for in-progress week.
-- Matches Tableau's LF worksheet column order plus weekly grain columns.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

-- LF thresholds (Tableau parameters 3-6): Bronze/Silver/Gold/Platinum
DECLARE @lf_bronze decimal(9,6)   = 0.980;
DECLARE @lf_silver decimal(9,6)   = 0.990;
DECLARE @lf_gold   decimal(9,6)   = 0.995;
DECLARE @lf_plat   decimal(9,6)   = 1.000;

;WITH del AS (
    SELECT ServiceProviderID AS fc1, SUM(NumberOfDeliveries) AS deliveries
    FROM   cache.Scorecard_DeliveryCounts
    WHERE  DeliveryDate BETWEEN @WeekStartingDate AND @WeekEndingDate
    GROUP BY ServiceProviderID
),
lf AS (
    SELECT Location AS fc1, COUNT(*) AS lf_count
    FROM   cache.Scorecard_LostFreight
    WHERE  NoteDate BETWEEN @WeekStartingDate AND @WeekEndingDate
    GROUP BY Location
),
merged AS (
    SELECT
        COALESCE(del.fc1, lf.fc1)                            AS fc1,
        ISNULL(del.deliveries, 0)                            AS deliveries,
        ISNULL(lf.lf_count, 0)                               AS lf_count
    FROM del
    FULL OUTER JOIN lf ON lf.fc1 = del.fc1
)
SELECT
    @WeekStartingDate                                         AS week_starting_date,
    @WeekEndingDate                                           AS week_ending_date,
    m.fc1                                                     AS fc1,
    reg.Region                                                AS region,
    m.deliveries                                              AS deliveries,
    m.lf_count                                                AS lf_count,
    CASE WHEN m.deliveries = 0 THEN NULL
         ELSE CAST(1.0 - (CAST(m.lf_count AS float) / m.deliveries) AS decimal(9,6))
    END                                                       AS pct_lost_freight,
    CASE WHEN m.deliveries = 0 THEN NULL
         ELSE CAST(m.lf_count / (m.deliveries / 1000.0) AS decimal(12,4))
    END                                                       AS lf_per_thousand,
    CASE
        WHEN m.deliveries = 0                                                 THEN 5
        WHEN 1.0 - (CAST(m.lf_count AS float) / m.deliveries) >= @lf_plat     THEN 5
        WHEN 1.0 - (CAST(m.lf_count AS float) / m.deliveries) >= @lf_gold     THEN 4
        WHEN 1.0 - (CAST(m.lf_count AS float) / m.deliveries) >= @lf_silver   THEN 3
        WHEN 1.0 - (CAST(m.lf_count AS float) / m.deliveries) >= @lf_bronze   THEN 2
        ELSE 1
    END                                                       AS lf_score
FROM merged m
LEFT JOIN cache.FC12regions reg ON reg.FC1 = m.fc1;
