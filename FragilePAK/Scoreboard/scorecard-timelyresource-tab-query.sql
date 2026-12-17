-- ============================================================================
-- Scorecard Timely Resource tab — one row per FC per ISO week (Mon-Sun).
-- Contains the big CASE from Tableau, cache.miles_zips + cache.fn_diff_business_days.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

-- Timely tier thresholds
DECLARE @tm_partner decimal(9,6) = 0.75;
DECLARE @tm_bronze  decimal(9,6) = 0.80;
DECLARE @tm_silver  decimal(9,6) = 0.85;
DECLARE @tm_gold    decimal(9,6) = 0.90;
DECLARE @tm_plat    decimal(9,6) = 0.95;

;WITH raw AS (
    SELECT
        t.fcp                                                                     AS fc1,
        t.partner_primary_order_id,
        t.Notecode,
        t.OH_Notecode,
        t.Zone,
        t.dl_zip_code,
        t.[Last Miles Distance]                                                   AS miles,
        t.scheduled_on,
        t.delivery_date_scheduled,
        t.offered_date_1,
        t.offered_date_2,
        t.offered_date_3
    FROM cache.Timely_Resorces t
    WHERE t.scheduled_on BETWEEN @WeekStartingDate AND @WeekEndingDate
      AND t.[Last Miles Distance] <= 150
      AND t.Zone NOT IN ('ZZ','YY','F','G')
),
flagged AS (
    SELECT
        fc1,
        partner_primary_order_id,
        CASE
            WHEN Notecode IS NOT NULL THEN 0
            WHEN OH_Notecode IS NOT NULL THEN 1

            WHEN FLOOR(cache.fn_diff_business_days(scheduled_on, delivery_date_scheduled)) <= 6
                 AND dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 0 AND 50 THEN 1
            WHEN FLOOR(cache.fn_diff_business_days(scheduled_on, delivery_date_scheduled)) <= 7
                 AND dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 51 AND 125 THEN 1
            WHEN FLOOR(cache.fn_diff_business_days(scheduled_on, delivery_date_scheduled)) <= 15
                 AND dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 126 AND 150 THEN 1

            WHEN dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 0 AND 50
                 AND offered_date_1 IS NOT NULL AND offered_date_2 IS NOT NULL THEN 1
            WHEN dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 51 AND 75
                 AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1
            WHEN dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 76 AND 100
                 AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1
            WHEN dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 101 AND 125
                 AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1
            WHEN dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
                 AND miles BETWEEN 126 AND 150
                 AND offered_date_1 IS NOT NULL THEN 1

            WHEN FLOOR(cache.fn_diff_business_days(scheduled_on, delivery_date_scheduled)) <= 6
                 AND Zone = 'A' THEN 1
            WHEN FLOOR(cache.fn_diff_business_days(scheduled_on, delivery_date_scheduled)) <= 7
                 AND Zone IN ('B','C','D') THEN 1
            WHEN FLOOR(cache.fn_diff_business_days(scheduled_on, delivery_date_scheduled)) <= 15
                 AND Zone = 'E' THEN 1

            WHEN Zone = 'A' AND offered_date_1 IS NOT NULL AND offered_date_2 IS NOT NULL THEN 1
            WHEN Zone = 'B' AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1
            WHEN Zone = 'C' AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1
            WHEN Zone = 'D' AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1
            WHEN Zone = 'E' AND offered_date_1 IS NOT NULL AND offered_date_3 IS NOT NULL THEN 1

            ELSE 0
        END AS timely
    FROM raw
),
agg AS (
    SELECT
        fc1,
        COUNT(partner_primary_order_id)                         AS orders_sched,
        SUM(timely)                                             AS timely_count
    FROM flagged
    GROUP BY fc1
)
SELECT
    @WeekStartingDate                                           AS week_starting_date,
    @WeekEndingDate                                             AS week_ending_date,
    a.fc1                                                       AS fc1,
    reg.Region                                                  AS region,
    a.orders_sched                                              AS orders_sched,
    a.timely_count                                              AS timely_count,
    CASE WHEN a.orders_sched = 0 THEN 0
         ELSE CAST(a.timely_count * 1.0 / a.orders_sched AS decimal(9,6))
    END                                                         AS timely_pct,
    CASE WHEN a.orders_sched = 0 THEN NULL
         ELSE CAST(a.timely_count / (a.orders_sched / 1000.0) AS decimal(12,4))
    END                                                         AS timely_per_thousand,
    CASE
        WHEN a.orders_sched = 0                                              THEN 1
        WHEN a.timely_count * 1.0 / a.orders_sched >= @tm_plat               THEN 5
        WHEN a.timely_count * 1.0 / a.orders_sched >= @tm_gold               THEN 4
        WHEN a.timely_count * 1.0 / a.orders_sched >= @tm_silver             THEN 3
        WHEN a.timely_count * 1.0 / a.orders_sched >= @tm_bronze             THEN 2
        WHEN a.timely_count * 1.0 / a.orders_sched >= @tm_partner            THEN 1
        ELSE 1
    END                                                         AS timely_score
FROM agg a
LEFT JOIN cache.FC12regions reg ON reg.FC1 = a.fc1;
