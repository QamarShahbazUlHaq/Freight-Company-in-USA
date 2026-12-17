-- ============================================================================
-- Scorecard TPS tab — one row per FC per ISO week (Mon-Sun).
-- TPS = Average PPR (Perfect Partner) Days. Lower = better.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

-- TPS thresholds (Tableau parameters 15-18). Inverted: lower days = higher medal.
DECLARE @t_bronze decimal(10,2) = 3.10;
DECLARE @t_silver decimal(10,2) = 2.10;
DECLARE @t_gold   decimal(10,2) = 1.10;
DECLARE @t_plat   decimal(10,2) = 1.00;

;WITH del AS (
    SELECT ServiceProviderID AS fc1, SUM(NumberOfDeliveries) AS deliveries
    FROM   cache.Scorecard_DeliveryCounts
    WHERE  DeliveryDate BETWEEN @WeekStartingDate AND @WeekEndingDate
    GROUP BY ServiceProviderID
),
ppr_daily AS (
    SELECT
        ServiceProviderID                            AS fc1,
        CAST(AddedToTable AS date)                   AS ddate,
        AVG(CAST(NumberOfDays AS decimal(10,2)))     AS ppr_days
    FROM   dbo.tagnet_reporting_PerfectPartner
    WHERE  CAST(AddedToTable AS date) BETWEEN @WeekStartingDate AND @WeekEndingDate
      AND (OrderStatus IN ('Dock Search','Onboard Required','Onboard Required w BOL',
                           'Photos Needed','Photos Needed - Packaged Return',
                           'PODS Needed','Returns Needing Onboard')
           OR LEFT(OrderStatus, 16) = 'Resources Needed')
    GROUP BY ServiceProviderID, CAST(AddedToTable AS date)
),
ppr_avg AS (
    SELECT fc1, CAST(AVG(ppr_days) AS decimal(10,2)) AS avg_ppr_days
    FROM   ppr_daily
    GROUP BY fc1
),
merged AS (
    SELECT COALESCE(del.fc1, p.fc1)                                           AS fc1,
           ISNULL(del.deliveries, 0)                                          AS deliveries,
           CASE WHEN ISNULL(del.deliveries, 0) > 0 THEN ISNULL(p.avg_ppr_days, 10)
                ELSE 10
           END                                                                AS avg_ppr_days
    FROM del
    FULL OUTER JOIN ppr_avg p ON p.fc1 = del.fc1
)
SELECT
    @WeekStartingDate                                                       AS week_starting_date,
    @WeekEndingDate                                                         AS week_ending_date,
    m.fc1                                                                   AS fc1,
    reg.Region                                                              AS region,
    m.deliveries                                                            AS deliveries,
    m.avg_ppr_days                                                          AS avg_ppr_days,
    CASE
        WHEN m.avg_ppr_days IS NULL                   THEN 5
        WHEN m.avg_ppr_days <= @t_plat                THEN 5
        WHEN m.avg_ppr_days <= @t_gold                THEN 4
        WHEN m.avg_ppr_days <= @t_silver              THEN 3
        WHEN m.avg_ppr_days <= @t_bronze              THEN 2
        ELSE 1
    END                                                                     AS tps_score
FROM merged m
LEFT JOIN cache.FC12regions reg ON reg.FC1 = m.fc1;
