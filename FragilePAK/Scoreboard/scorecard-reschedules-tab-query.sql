-- ============================================================================
-- Scorecard Reschedules tab — one row per FC per ISO week (Mon-Sun).
-- @WeekStartingDate = Monday of target week. @WeekEndingDate = Sunday or today.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

-- Reschedules thresholds (Tableau parameters 19-22)
DECLARE @r_bronze decimal(9,6) = 0.975;
DECLARE @r_silver decimal(9,6) = 0.980;
DECLARE @r_gold   decimal(9,6) = 0.985;
DECLARE @r_plat   decimal(9,6) = 0.990;

;WITH del AS (
    SELECT ServiceProviderID AS fc1, SUM(NumberOfDeliveries) AS deliveries
    FROM   cache.Scorecard_DeliveryCounts
    WHERE  DeliveryDate BETWEEN @WeekStartingDate AND @WeekEndingDate
    GROUP BY ServiceProviderID
),
rs AS (
    SELECT ServiceProviderID AS fc1, COUNT(*) AS resched_count
    FROM   cache.Scorecard_Reschedules
    WHERE  NoteDate >= @WeekStartingDate AND NoteDate < DATEADD(day, 1, @WeekEndingDate)
    GROUP BY ServiceProviderID
),
merged AS (
    SELECT COALESCE(del.fc1, rs.fc1) AS fc1,
           ISNULL(del.deliveries, 0) AS deliveries,
           ISNULL(rs.resched_count, 0) AS resched_count
    FROM del
    FULL OUTER JOIN rs ON rs.fc1 = del.fc1
)
SELECT
    @WeekStartingDate                                                         AS week_starting_date,
    @WeekEndingDate                                                           AS week_ending_date,
    m.fc1                                                                     AS fc1,
    reg.Region                                                                AS region,
    m.deliveries                                                              AS deliveries,
    m.resched_count                                                           AS resched_count,
    CASE WHEN m.deliveries = 0 THEN NULL
         ELSE CAST(CASE WHEN 1.0 - (CAST(m.resched_count AS float) / m.deliveries) < 0
                        THEN 0.0
                        ELSE 1.0 - (CAST(m.resched_count AS float) / m.deliveries)
                   END AS decimal(9,6))
    END                                                                       AS resched_pct,
    CASE WHEN m.deliveries = 0 THEN NULL
         ELSE CAST(m.resched_count / (m.deliveries / 1000.0) AS decimal(12,4))
    END                                                                       AS resched_per_thousand,
    CASE
        WHEN m.deliveries = 0 THEN NULL
        WHEN 1.0 - (CAST(m.resched_count AS float) / m.deliveries) >= @r_plat   THEN 5
        WHEN 1.0 - (CAST(m.resched_count AS float) / m.deliveries) >= @r_gold   THEN 4
        WHEN 1.0 - (CAST(m.resched_count AS float) / m.deliveries) >= @r_silver THEN 3
        WHEN 1.0 - (CAST(m.resched_count AS float) / m.deliveries) >= @r_bronze THEN 2
        ELSE 1
    END                                                                       AS resched_score
FROM merged m
LEFT JOIN cache.FC12regions reg ON reg.FC1 = m.fc1;
