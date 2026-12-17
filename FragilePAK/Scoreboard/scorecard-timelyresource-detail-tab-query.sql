-- ============================================================================
-- Scorecard Timely Resource (Detailed) — row-level, trailing 14 days ending @SnapshotDate
-- Same CASE flag as the aggregate tab, emitted per row.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @from date = DATEADD(day, -14, @SnapshotDate);
DECLARE @to   date = @SnapshotDate;

-- A PPID could theoretically appear twice on the same scheduled_on if the source has
-- duplicate rows (we observed 1 in every ~8300). ROW_NUMBER collapses to a single row
-- per (PPID, scheduled_on), preferring the row with the most offered-dates populated.
WITH ranked AS (
    SELECT
        t.*,
        ROW_NUMBER() OVER (
            PARTITION BY t.partner_primary_order_id, t.scheduled_on
            ORDER BY
                CASE WHEN t.offered_date_4 IS NOT NULL THEN 1 ELSE 0 END DESC,
                CASE WHEN t.offered_date_3 IS NOT NULL THEN 1 ELSE 0 END DESC,
                CASE WHEN t.offered_date_2 IS NOT NULL THEN 1 ELSE 0 END DESC,
                CASE WHEN t.offered_date_1 IS NOT NULL THEN 1 ELSE 0 END DESC,
                t.Job_Rec_ID DESC
        ) AS rn
    FROM cache.Timely_Resorces t
    WHERE t.scheduled_on BETWEEN @from AND @to
      AND t.[Last Miles Distance] <= 150
      AND t.Zone NOT IN ('ZZ','YY','F','G')
      AND t.partner_primary_order_id IS NOT NULL
      AND t.scheduled_on IS NOT NULL
)
SELECT
    t.partner_primary_order_id                               AS partner_primary_order_id,
    t.scheduled_on                                           AS scheduled_on,
    t.fcp                                                    AS fc1,
    t.Zone                                                   AS zone,
    t.[Last Miles Distance]                                  AS miles,
    CASE WHEN t.OH_Notecode IS NULL THEN 0 ELSE 1 END        AS oh,
    CASE WHEN t.CP IS NULL          THEN 0 ELSE 1 END        AS cp,
    CASE WHEN t.F2 IS NULL          THEN 0 ELSE 1 END        AS f2,
    t.dl_zip_code                                            AS dl_zip_code,
    t.re_date                                                AS re_date,
    CASE
        WHEN t.first_available_date_fa > t.delivery_date_scheduled
             THEN t.delivery_date_scheduled
        ELSE t.first_available_date_fa
    END                                                      AS fa_date,
    t.delivery_date_scheduled                                AS delivery_date_scheduled,
    t.offered_date_1                                         AS offered_date_1,
    t.offered_date_2                                         AS offered_date_2,
    t.offered_date_3                                         AS offered_date_3,
    t.offered_date_4                                         AS offered_date_4,
    t.Notecode                                               AS notecode,
    CASE
        WHEN t.Notecode IS NOT NULL THEN 0
        WHEN t.OH_Notecode IS NOT NULL THEN 1
        WHEN FLOOR(cache.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 6
             AND t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 0 AND 50 THEN 1
        WHEN FLOOR(cache.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 7
             AND t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 51 AND 125 THEN 1
        WHEN FLOOR(cache.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 15
             AND t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 126 AND 150 THEN 1
        WHEN t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 0 AND 50
             AND t.offered_date_1 IS NOT NULL AND t.offered_date_2 IS NOT NULL THEN 1
        WHEN t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 51 AND 75
             AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
        WHEN t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 76 AND 100
             AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
        WHEN t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 101 AND 125
             AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
        WHEN t.dl_zip_code IN (SELECT Zipcode FROM cache.Miles_zips)
             AND t.[Last Miles Distance] BETWEEN 126 AND 150
             AND t.offered_date_1 IS NOT NULL THEN 1
        WHEN FLOOR(cache.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 6
             AND t.Zone = 'A' THEN 1
        WHEN FLOOR(cache.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 7
             AND t.Zone IN ('B','C','D') THEN 1
        WHEN FLOOR(cache.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 15
             AND t.Zone = 'E' THEN 1
        WHEN t.Zone = 'A' AND t.offered_date_1 IS NOT NULL AND t.offered_date_2 IS NOT NULL THEN 1
        WHEN t.Zone IN ('B','C','D','E') AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
        ELSE 0
    END                                                      AS timely
FROM ranked t
WHERE t.rn = 1;
