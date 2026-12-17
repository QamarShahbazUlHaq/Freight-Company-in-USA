-- ============================================================================
-- Scorecard Service Failures tab — one row per FC per ISO week (Mon-Sun).
-- @WeekStartingDate = Monday of target week. week_ending_date = Sunday or today.
-- NC, DS, Service Failure = filtered counts by AccessorialCode.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

DECLARE @sf_bronze decimal(9,6) = 0.9850;
DECLARE @sf_silver decimal(9,6) = 0.9875;
DECLARE @sf_gold   decimal(9,6) = 0.9900;
DECLARE @sf_plat   decimal(9,6) = 0.9950;

;WITH del AS (
    SELECT ServiceProviderID AS fc1, SUM(NumberOfDeliveries) AS deliveries
    FROM   cache.Scorecard_DeliveryCounts
    WHERE  DeliveryDate BETWEEN @WeekStartingDate AND @WeekEndingDate
    GROUP BY ServiceProviderID
),
sf_raw AS (
    SELECT DISTINCT
           ServiceProviderID AS fc1,
           PartnerPrimaryOrderID,
           AccessorialCode
    FROM   cache.Scorecard_ServiceFailures
    WHERE  CreatedDate >= @WeekStartingDate AND CreatedDate < DATEADD(day, 1, @WeekEndingDate)
),
sf AS (
    SELECT
        fc1,
        COUNT(*)                                                                  AS sf_count,
        COUNT(CASE WHEN AccessorialCode = 'Service Failure' THEN 1 END)           AS service_failure_count,
        COUNT(CASE WHEN AccessorialCode = 'DS' THEN 1 END)                        AS ds_count,
        COUNT(CASE WHEN AccessorialCode = 'NC' THEN 1 END)                        AS nc_count
    FROM sf_raw
    GROUP BY fc1
),
merged AS (
    SELECT COALESCE(del.fc1, sf.fc1)                   AS fc1,
           ISNULL(del.deliveries, 0)                   AS deliveries,
           ISNULL(sf.sf_count, 0)                      AS sf_count,
           ISNULL(sf.service_failure_count, 0)         AS service_failure_count,
           ISNULL(sf.ds_count, 0)                      AS ds_count,
           ISNULL(sf.nc_count, 0)                      AS nc_count
    FROM del
    FULL OUTER JOIN sf ON sf.fc1 = del.fc1
)
SELECT
    @WeekStartingDate                                                      AS week_starting_date,
    @WeekEndingDate                                                        AS week_ending_date,
    m.fc1                                                                  AS fc1,
    reg.Region                                                             AS region,
    m.deliveries                                                           AS deliveries,
    m.nc_count                                                             AS nc_count,
    m.ds_count                                                             AS ds_count,
    m.service_failure_count                                                AS service_failure_count,
    m.sf_count                                                             AS sf_count,
    CASE WHEN m.deliveries = 0 THEN NULL
         ELSE CAST((m.deliveries - m.sf_count) * 1.0 / m.deliveries AS decimal(9,6))
    END                                                                    AS pct_sf,
    CASE WHEN m.deliveries = 0 THEN NULL
         ELSE CAST(m.sf_count / (m.deliveries / 1000.0) AS decimal(12,4))
    END                                                                    AS sf_per_thousand,
    CASE
        WHEN m.deliveries = 0 THEN NULL
        WHEN (m.deliveries - m.sf_count) * 1.0 / m.deliveries >= @sf_plat   THEN 5
        WHEN (m.deliveries - m.sf_count) * 1.0 / m.deliveries >= @sf_gold   THEN 4
        WHEN (m.deliveries - m.sf_count) * 1.0 / m.deliveries >= @sf_silver THEN 3
        WHEN (m.deliveries - m.sf_count) * 1.0 / m.deliveries >= @sf_bronze THEN 2
        ELSE 1
    END                                                                    AS sf_score
FROM merged m
LEFT JOIN cache.FC12regions reg ON reg.FC1 = m.fc1;
