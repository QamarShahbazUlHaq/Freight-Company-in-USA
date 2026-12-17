-- ============================================================================
-- Scorecard FA (First Available) tab — one row per FC × mileage-range per ISO week.
-- Grain: (FC1, MileageRange). Join key to FC12regions is FCP (varchar(5)).
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

-- FA thresholds — different bands per mileage range. Lower days = higher medal.
-- 0-50 mi: P23-P26
DECLARE @fa_short_bronze decimal(10,2) = 4.00;
DECLARE @fa_short_silver decimal(10,2) = 3.50;
DECLARE @fa_short_gold   decimal(10,2) = 3.00;
DECLARE @fa_short_plat   decimal(10,2) = 2.50;
-- 51-150 mi: P27-P30
DECLARE @fa_long_bronze decimal(10,2) = 6.75;
DECLARE @fa_long_silver decimal(10,2) = 6.50;
DECLARE @fa_long_gold   decimal(10,2) = 6.25;
DECLARE @fa_long_plat   decimal(10,2) = 6.00;

;WITH fa AS (
    SELECT
        FCP                                                          AS fc1,
        [Mileage Range]                                              AS mileage_range,
        partnerprimaryorderid,
        [FA Days]                                                    AS fa_days,
        Distance
    FROM cache.Scorecard_FirstAvailable
    WHERE [RE Date] >= @WeekStartingDate AND [RE Date] < DATEADD(day, 1, @WeekEndingDate)
),
fa_agg AS (
    SELECT
        fc1,
        mileage_range,
        COUNT(DISTINCT partnerprimaryorderid)                        AS loads_cnt,
        CAST(AVG(CAST(fa_days  AS decimal(10,2))) AS decimal(10,2))  AS avg_fa_days,
        CAST(AVG(CAST(Distance AS decimal(10,2))) AS decimal(10,2))  AS avg_distance
    FROM fa
    GROUP BY fc1, mileage_range
),
fa_total AS (
    SELECT fc1, SUM(loads_cnt) AS total_loads
    FROM fa_agg
    GROUP BY fc1
)
SELECT
    @WeekStartingDate                                                AS week_starting_date,
    @WeekEndingDate                                                  AS week_ending_date,
    a.fc1                                                            AS fc1,
    reg.Region                                                       AS region,
    a.mileage_range                                                  AS mileage_range,
    a.loads_cnt                                                      AS loads_cnt,
    CASE WHEN t.total_loads = 0 OR t.total_loads IS NULL THEN NULL
         ELSE CAST(a.loads_cnt * 1.0 / t.total_loads AS decimal(9,6))
    END                                                              AS pct_of_loads,
    a.avg_distance                                                   AS avg_distance,
    a.avg_fa_days                                                    AS avg_fa_days,
    CASE
        WHEN a.mileage_range IS NULL                                 THEN 5
        WHEN a.mileage_range = '0-50' THEN
             CASE
                 WHEN a.avg_fa_days IS NULL                          THEN 5
                 WHEN a.avg_fa_days <= @fa_short_plat                THEN 5
                 WHEN a.avg_fa_days <= @fa_short_gold                THEN 4
                 WHEN a.avg_fa_days <= @fa_short_silver              THEN 3
                 WHEN a.avg_fa_days <= @fa_short_bronze              THEN 2
                 ELSE 1
             END
        WHEN a.mileage_range = '51-150+' THEN
             CASE
                 WHEN a.avg_fa_days IS NULL                          THEN 5
                 WHEN a.avg_fa_days <= @fa_long_plat                 THEN 5
                 WHEN a.avg_fa_days <= @fa_long_gold                 THEN 4
                 WHEN a.avg_fa_days <= @fa_long_silver               THEN 3
                 WHEN a.avg_fa_days <= @fa_long_bronze               THEN 2
                 ELSE 1
             END
        ELSE NULL
    END                                                              AS fa_score
FROM fa_agg a
LEFT JOIN fa_total t ON t.fc1 = a.fc1
LEFT JOIN cache.FC12regions reg ON reg.FC1 = a.fc1;
