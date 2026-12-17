-- ============================================================================
-- Scorecard Leaderboard tab — one row per FC per ISO week (Mon-Sun).
-- All 7 category scores + Overall + Medal. Reuses the same aggregate logic
-- as the individual tab queries and joins at FC.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

/*
DECLARE @BeginDate date = '2026-05-04'
DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @BeginDate);
DECLARE @EndDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;
*/
-- Thresholds (mirror the individual tab queries)
DECLARE @lf_bronze decimal(9,6) = 0.980, @lf_silver decimal(9,6) = 0.990, @lf_gold decimal(9,6) = 0.995, @lf_plat decimal(9,6) = 1.000;
DECLARE @r_bronze  decimal(9,6) = 0.975, @r_silver  decimal(9,6) = 0.980, @r_gold  decimal(9,6) = 0.985, @r_plat  decimal(9,6) = 0.990;
DECLARE @sf_bronze decimal(9,6) = 0.9850, @sf_silver decimal(9,6) = 0.9875, @sf_gold decimal(9,6) = 0.9900, @sf_plat decimal(9,6) = 0.9950;
DECLARE @e_bronze  decimal(9,6) = 0.90,  @e_silver  decimal(9,6) = 0.92,  @e_gold  decimal(9,6) = 0.96,  @e_plat  decimal(9,6) = 0.98;
DECLARE @t_bronze  decimal(10,2)= 3.10,  @t_silver  decimal(10,2)= 2.10,  @t_gold  decimal(10,2)= 1.10,  @t_plat  decimal(10,2)= 1.00;
DECLARE @fa_short_bronze decimal(10,2)= 4.00, @fa_short_silver decimal(10,2)= 3.50, @fa_short_gold decimal(10,2)= 3.00, @fa_short_plat decimal(10,2)= 2.50;
DECLARE @fa_long_bronze  decimal(10,2)= 6.75, @fa_long_silver  decimal(10,2)= 6.50, @fa_long_gold  decimal(10,2)= 6.25, @fa_long_plat  decimal(10,2)= 6.00;
DECLARE @tm_partner decimal(9,6)=0.75, @tm_bronze decimal(9,6)=0.80, @tm_silver decimal(9,6)=0.85, @tm_gold decimal(9,6)=0.90, @tm_plat decimal(9,6)=0.95;
DECLARE @ov_bronze decimal(4,2) = 1.80, @ov_silver decimal(4,2) = 2.60, @ov_gold decimal(4,2) = 3.40, @ov_plat decimal(4,2) = 4.20;
DECLARE @bg_bronze DECIMAL(9,6) = 0.700000, @bg_silver DECIMAL(9,6) = 0.800000, @bg_gold   DECIMAL(9,6) = 0.900000,    @bg_plat   DECIMAL(9,6) = 0.950000; 
DECLARE @gf_bronze DECIMAL(9,6) = 0.700000, @gf_silver DECIMAL(9,6) = 0.800000, @gf_gold   DECIMAL(9,6) = 0.900000,    @gf_plat   DECIMAL(9,6) = 0.950000; 

;WITH del AS (
    SELECT ServiceProviderID AS fc1, SUM(NumberOfDeliveries) AS deliveries
    FROM   caching.FCT_TEMP_Scorecard_DeliveryCounts
    WHERE  DeliveryDate BETWEEN @BeginDate AND @EndDate
    GROUP BY ServiceProviderID
),
/*
lf AS (
    SELECT Location AS fc1, COUNT(*) AS lf_count
    FROM   caching.FCT_TEMP_Scorecard_LostFreight
    WHERE  NoteDate BETWEEN @BeginDate AND @EndDate
    GROUP BY Location
),
rs AS (
    SELECT ServiceProviderID AS fc1, COUNT(*) AS resched_count
    FROM   caching.FCT_TEMP_Scorecard_Reschedules
    WHERE  NoteDate >= @BeginDate AND NoteDate < DATEADD(day, 1, @EndDate)
    GROUP BY ServiceProviderID
),*/
sf_raw AS (
    SELECT DISTINCT ServiceProviderID AS fc1, PartnerPrimaryOrderID
    FROM caching.FCT_TEMP_Scorecard_ServiceFailures
    WHERE CreatedDate >= @BeginDate AND CreatedDate < DATEADD(day, 1, @EndDate)
),
sf AS (
    SELECT fc1, COUNT(*) AS sf_count
    FROM sf_raw
    GROUP BY fc1
),
ed_rows AS (
    SELECT DISTINCT FC AS fc1, partnerprimaryorderid, Jobtype, Deliveries, eDemand, OFDscans, ExpectedScans
    FROM caching.FCT_TEMP_Scorecard_EDemand
    WHERE ddate BETWEEN @BeginDate AND @EndDate
),
ed AS (
    SELECT fc1,
           SUM(ISNULL(Deliveries, 0))	  AS delivery_cnt,
           SUM(ISNULL(eDemand, 0))	     AS edemand_cnt,
           SUM(CASE WHEN Jobtype = 'PICKUP' THEN 0 ELSE ISNULL(OFDscans, 0) END)         AS ofd_scans,
           SUM(CASE WHEN Jobtype = 'PICKUP' THEN 0 ELSE ISNULL(ExpectedScans, 0) END)    AS expected_scans
    FROM ed_rows
    GROUP BY fc1
),
ppr_daily AS (
    SELECT ServiceProviderID AS fc1,
           CAST(AddedToTable AS date) AS ddate,
           AVG(CAST(NumberOfDays AS decimal(10,2))) AS ppr_days
    FROM dbo.tagnet_reporting_PerfectPartner
    WHERE CAST(AddedToTable AS date) BETWEEN @BeginDate AND @EndDate
      AND (OrderStatus IN ('Dock Search','Onboard Required','Onboard Required w BOL',
                           'Photos Needed','Photos Needed - Packaged Return',
                           'PODS Needed','Returns Needing Onboard')
           OR LEFT(OrderStatus, 16) = 'Resources Needed')
    GROUP BY ServiceProviderID, CAST(AddedToTable AS date)
),
ppr_avg AS (
    SELECT fc1, CAST(AVG(ppr_days) AS decimal(10,2)) AS avg_ppr_days
    FROM ppr_daily
    GROUP BY fc1
),
/*
fa_raw AS (
    SELECT FCP AS fc1, [Mileage Range] AS mileage_range, [FA Days] AS fa_days
    FROM caching.FCT_TEMP_Scorecard_FirstAvailable
    WHERE [RE Date] >= @BeginDate AND [RE Date] < DATEADD(day, 1, @EndDate)
),
fa_by_range AS (
    SELECT
        fc1,
        mileage_range,
        AVG(CAST(fa_days AS decimal(10,2))) AS avg_fa_days,
        CASE
            WHEN mileage_range IS NULL THEN 5
            WHEN mileage_range = '0-50' THEN
                 CASE WHEN AVG(CAST(fa_days AS decimal(10,2))) IS NULL       THEN 5
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_short_plat   THEN 5
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_short_gold   THEN 4
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_short_silver THEN 3
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_short_bronze THEN 2
                      ELSE 1 END
            WHEN mileage_range = '51-150+' THEN
                 CASE WHEN AVG(CAST(fa_days AS decimal(10,2))) IS NULL       THEN 5
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_long_plat    THEN 5
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_long_gold    THEN 4
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_long_silver  THEN 3
                      WHEN AVG(CAST(fa_days AS decimal(10,2))) <= @fa_long_bronze  THEN 2
                      ELSE 1 END
            ELSE NULL
        END AS fa_score_range
    FROM fa_raw
    GROUP BY fc1, mileage_range
),
fa AS (
    SELECT fc1, CAST(AVG(CAST(fa_score_range AS float)) AS decimal(4,2)) AS avg_fa_score
    FROM fa_by_range
    WHERE fa_score_range IS NOT NULL
    GROUP BY fc1
),*/
timely_raw AS (
    SELECT
        t.fcp AS fc1,
        CASE
            WHEN t.Notecode IS NOT NULL THEN 0
            WHEN t.OH_Notecode IS NOT NULL THEN 1
            WHEN FLOOR(caching.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 6
                 AND t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 0 AND 50 THEN 1
            WHEN FLOOR(caching.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 7
                 AND t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 51 AND 125 THEN 1
            WHEN FLOOR(caching.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 15
                 AND t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 126 AND 150 THEN 1
            WHEN t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 0 AND 50
                 AND t.offered_date_1 IS NOT NULL AND t.offered_date_2 IS NOT NULL THEN 1
            WHEN t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 51 AND 75
                 AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
            WHEN t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 76 AND 100
                 AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
            WHEN t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 101 AND 125
                 AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
            WHEN t.dl_zip_code IN (SELECT Zipcode FROM caching.FCT_TEMP_Miles_zips)
                 AND t.[Last Miles Distance] BETWEEN 126 AND 150
                 AND t.offered_date_1 IS NOT NULL THEN 1
            WHEN FLOOR(caching.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 6
                 AND t.Zone = 'A' THEN 1
            WHEN FLOOR(caching.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 7
                 AND t.Zone IN ('B','C','D') THEN 1
            WHEN FLOOR(caching.fn_diff_business_days(t.scheduled_on, t.delivery_date_scheduled)) <= 15
                 AND t.Zone = 'E' THEN 1
            WHEN t.Zone = 'A' AND t.offered_date_1 IS NOT NULL AND t.offered_date_2 IS NOT NULL THEN 1
            WHEN t.Zone IN ('B','C','D','E') AND t.offered_date_1 IS NOT NULL AND t.offered_date_3 IS NOT NULL THEN 1
            ELSE 0
        END AS timely
    FROM [LV-Reporting].[tagnet_reporting].[cache].Timely_Resorces t
    WHERE t.scheduled_on BETWEEN @BeginDate AND @EndDate
      AND t.[Last Miles Distance] <= 150
      AND t.Zone NOT IN ('ZZ','YY','F','G')
),

timely AS (
    SELECT fc1, COUNT(*) AS orders_sched, SUM(timely) AS timely_count
    FROM timely_raw
    GROUP BY fc1
),
booties_raw AS ( 
	SELECT *
	FROM caching.FCT_TEMP_Booties_And_Gloves
	WHERE
		[DLDate] BETWEEN @BeginDate AND @EndDate
		OR [DLDate] BETWEEN @BeginDate AND @EndDate
 
),
booties as 
(
SELECT
        serviceproviderid as fc1,
        COUNT(DISTINCT partnerprimaryorderid)  total_pro,
        COUNT(DISTINCT CASE WHEN ValidFlag = 1 THEN partnerprimaryorderid END) AS valid_count
    FROM booties_raw
    GROUP BY serviceproviderid
),
geofence_raw AS ( 
	SELECT *
	FROM caching.FCT_TEMP_Aditional_Time_On_Site
	WHERE
		cast(StartDateTime as date) BETWEEN @BeginDate AND @EndDate 
),
geofence as 
(
SELECT
        MasterSP as fc1,
        COUNT(DISTINCT PartnerPrimaryOrderID)  total_pro,
        COUNT(DISTINCT CASE WHEN ValidationStatus = 'VALID' THEN PartnerPrimaryOrderID END) AS valid_count
    FROM geofence_raw
    GROUP BY MasterSP
),
NPS_raw AS ( 
	SELECT nps.ServiceProviderID,ats.ValidationStatus,[Option],
	CASE
            WHEN [Option] IN (9,10)
                 AND ats.ValidationStatus = 'Invalid'
                THEN 0
            WHEN [Option] = 10 THEN 5
            WHEN [Option] = 9  THEN 4
            WHEN [Option] = 8  THEN 3
            WHEN [Option] = 7  THEN 2
            ELSE 1
       END AS NPS_score
	FROM caching.FCT_TEMP_Scorecard_NPS_Data nps 
	left join caching.FCT_TEMP_Aditional_Time_On_Site ats 
	on nps.PartnerPrimaryOrderID=ats.PartnerPrimaryOrderID
	WHERE
		cast(StartDateTime as date) BETWEEN @BeginDate AND @EndDate 
),
NPS as 
(
SELECT
        ServiceProviderID as fc1,
        avg( NPS_score) NPS_score
    FROM NPS_raw
    GROUP BY ServiceProviderID
),
-- ----- Scored per FC -----
scored AS (
    SELECT
        del.fc1,
        ISNULL(del.deliveries, 0)                          AS deliveries,

        /*CASE
            WHEN ISNULL(del.deliveries, 0) = 0	   THEN 5
            WHEN 1.0 - (CAST(ISNULL(lf.lf_count, 0) AS float) / del.deliveries) >= @lf_plat       THEN 5
            WHEN 1.0 - (CAST(ISNULL(lf.lf_count, 0) AS float) / del.deliveries) >= @lf_gold       THEN 4
            WHEN 1.0 - (CAST(ISNULL(lf.lf_count, 0) AS float) / del.deliveries) >= @lf_silver     THEN 3
            WHEN 1.0 - (CAST(ISNULL(lf.lf_count, 0) AS float) / del.deliveries) >= @lf_bronze     THEN 2
            ELSE 1
        END	AS lf_score,

        CASE
            WHEN ISNULL(del.deliveries, 0) = 0  THEN NULL
            WHEN 1.0 - (CAST(ISNULL(rs.resched_count, 0) AS float) / del.deliveries) >= @r_plat THEN 5
            WHEN 1.0 - (CAST(ISNULL(rs.resched_count, 0) AS float) / del.deliveries) >= @r_gold THEN 4
            WHEN 1.0 - (CAST(ISNULL(rs.resched_count, 0) AS float) / del.deliveries) >= @r_silver THEN 3
            WHEN 1.0 - (CAST(ISNULL(rs.resched_count, 0) AS float) / del.deliveries) >= @r_bronze THEN 2
            ELSE 1
        END	AS resched_score,*/

        CASE
            WHEN ISNULL(del.deliveries, 0) = 0	       THEN NULL
            WHEN (del.deliveries - ISNULL(sf.sf_count, 0)) * 1.0 / del.deliveries >= @sf_plat        THEN 5
            WHEN (del.deliveries - ISNULL(sf.sf_count, 0)) * 1.0 / del.deliveries >= @sf_gold        THEN 4
            WHEN (del.deliveries - ISNULL(sf.sf_count, 0)) * 1.0 / del.deliveries >= @sf_silver      THEN 3
            WHEN (del.deliveries - ISNULL(sf.sf_count, 0)) * 1.0 / del.deliveries >= @sf_bronze      THEN 2
            ELSE 1
        END	AS sf_score,

        CASE
            WHEN ed.delivery_cnt IS NULL AND ed.expected_scans IS NULL THEN NULL
            WHEN (
                ((CASE WHEN ISNULL(ed.delivery_cnt, 0) = 0 THEN 0 ELSE ed.edemand_cnt * 1.0 / ed.delivery_cnt END)
               + (CASE WHEN ISNULL(ed.expected_scans, 0) = 0 THEN 0 ELSE ed.ofd_scans * 1.0 / ed.expected_scans END))
                / 2.0
            ) >= @e_plat	                     THEN 5
            WHEN (
                ((CASE WHEN ISNULL(ed.delivery_cnt, 0) = 0 THEN 0 ELSE ed.edemand_cnt * 1.0 / ed.delivery_cnt END)
               + (CASE WHEN ISNULL(ed.expected_scans, 0) = 0 THEN 0 ELSE ed.ofd_scans * 1.0 / ed.expected_scans END))
                / 2.0
            ) >= @e_gold	                     THEN 4
            WHEN (
                ((CASE WHEN ISNULL(ed.delivery_cnt, 0) = 0 THEN 0 ELSE ed.edemand_cnt * 1.0 / ed.delivery_cnt END)
               + (CASE WHEN ISNULL(ed.expected_scans, 0) = 0 THEN 0 ELSE ed.ofd_scans * 1.0 / ed.expected_scans END))
                / 2.0
            ) >= @e_silver	                   THEN 3
            WHEN (
                ((CASE WHEN ISNULL(ed.delivery_cnt, 0) = 0 THEN 0 ELSE ed.edemand_cnt * 1.0 / ed.delivery_cnt END)
               + (CASE WHEN ISNULL(ed.expected_scans, 0) = 0 THEN 0 ELSE ed.ofd_scans * 1.0 / ed.expected_scans END))
                / 2.0
            ) >= @e_bronze	                   THEN 2
            ELSE 1
        END	AS edemand_score,

        CASE
            WHEN ppr_avg.avg_ppr_days IS NULL              THEN 5
            WHEN ppr_avg.avg_ppr_days <= @t_plat           THEN 5
            WHEN ppr_avg.avg_ppr_days <= @t_gold           THEN 4
            WHEN ppr_avg.avg_ppr_days <= @t_silver         THEN 3
            WHEN ppr_avg.avg_ppr_days <= @t_bronze         THEN 2
            ELSE 1
        END	AS tps_score,

        /*CAST(fa.avg_fa_score AS tinyint)                    AS fa_score,*/

        CASE
            WHEN ISNULL(timely.orders_sched, 0) = 0                                       THEN 1
            WHEN timely.timely_count * 1.0 / timely.orders_sched >= @tm_plat              THEN 5
            WHEN timely.timely_count * 1.0 / timely.orders_sched >= @tm_gold              THEN 4
            WHEN timely.timely_count * 1.0 / timely.orders_sched >= @tm_silver            THEN 3
            WHEN timely.timely_count * 1.0 / timely.orders_sched >= @tm_bronze            THEN 2
            WHEN timely.timely_count * 1.0 / timely.orders_sched >= @tm_partner           THEN 1
            ELSE 1
        END	AS timely_score,
		
		CASE
            WHEN ISNULL(booties.valid_count, 0) = 0                                       THEN 1
            WHEN booties.valid_count * 1.0 / booties.total_pro >= @bg_plat              THEN 5
            WHEN booties.valid_count * 1.0 / booties.total_pro >= @bg_gold              THEN 4
            WHEN booties.valid_count * 1.0 / booties.total_pro >= @bg_silver            THEN 3
            WHEN booties.valid_count * 1.0 / booties.total_pro >= @bg_bronze            THEN 2
            ELSE 1
        END	AS booties_score,
		
		CASE
            WHEN ISNULL(geofence.valid_count, 0) = 0                                       THEN 1
            WHEN geofence.valid_count * 1.0 / geofence.total_pro >= @bg_plat              THEN 5
            WHEN geofence.valid_count * 1.0 / geofence.total_pro >= @bg_gold              THEN 4
            WHEN geofence.valid_count * 1.0 / geofence.total_pro >= @bg_silver            THEN 3
            WHEN geofence.valid_count * 1.0 / geofence.total_pro >= @bg_bronze            THEN 2
            ELSE 1
        END	AS geofence_score,
		NPS.NPS_score

    FROM del
    --LEFT JOIN lf       ON lf.fc1       = del.fc1
    --LEFT JOIN rs       ON rs.fc1       = del.fc1
    LEFT JOIN sf       ON sf.fc1       = del.fc1
    LEFT JOIN ed       ON ed.fc1       = del.fc1
    LEFT JOIN ppr_avg  ON ppr_avg.fc1  = del.fc1
    --LEFT JOIN fa       ON fa.fc1       = del.fc1
    LEFT JOIN timely   ON timely.fc1   = del.fc1
	LEFT JOIN booties  ON booties.fc1   = del.fc1
	left join geofence on geofence.fc1 = del.fc1 
	left join NPS on NPS.fc1 = del.fc1 

),
with_overall AS (
    SELECT *,
        CAST(
          (
		  /*ISNULL(lf_score, 0) 
         + ISNULL(resched_score, 0)
         + */
		 ISNULL(sf_score, 0)
         + ISNULL(edemand_score, 0)
         + ISNULL(tps_score, 0)
         --+ ISNULL(fa_score, 0)
         + ISNULL(timely_score, 0)
		 + ISNULL(booties_score, 0)
		 + ISNULL(geofence_score, 0)
		 + ISNULL(NPS_score, 0)
		 ) * 1.0
          / NULLIF(
              /*(CASE WHEN lf_score       IS NULL THEN 0 ELSE 1 END)
            + (CASE WHEN resched_score  IS NULL THEN 0 ELSE 1 END)
            +*/ 
			(CASE WHEN sf_score       IS NULL THEN 0 ELSE 1 END)
            + (CASE WHEN edemand_score  IS NULL THEN 0 ELSE 1 END)
            + (CASE WHEN tps_score      IS NULL THEN 0 ELSE 1 END)
            --+ (CASE WHEN fa_score       IS NULL THEN 0 ELSE 1 END)
            + (CASE WHEN timely_score   IS NULL THEN 0 ELSE 1 END)
			+ (CASE WHEN booties_score   IS NULL THEN 0 ELSE 1 END)
			+ (CASE WHEN geofence_score   IS NULL THEN 0 ELSE 1 END)
			+ (CASE WHEN NPS_score   IS NULL THEN 0 ELSE 1 END)
			, 0)
          AS decimal(4,2))                         AS overall_score
    FROM scored
)
SELECT
    @BeginDate                              AS week_starting_date,
    @EndDate                                AS week_ending_date,
    w.fc1                                          AS fc1,
    reg.Region                                     AS region,
    CASE
        WHEN w.overall_score IS NULL                                      THEN NULL
        WHEN ROUND(w.overall_score, 1) >= @ov_plat                        THEN 'Platinum'
        WHEN ROUND(w.overall_score, 1) >= @ov_gold                        THEN 'Gold'
        WHEN ROUND(w.overall_score, 1) >= @ov_silver                      THEN 'Silver'
        WHEN ROUND(w.overall_score, 1) >= @ov_bronze                      THEN 'Bronze'
        ELSE 'No medal'
    END                                            AS medal,
    w.deliveries                                   AS deliveries,
    --w.lf_score                                     AS lf_score,
    --w.resched_score                                AS resched_score,
    w.sf_score                                     AS sf_score,
    w.edemand_score                                AS edemand_score,
    w.tps_score                                    AS tps_score,
    --w.fa_score                                     AS fa_score,
    w.timely_score                                 AS timely_score,
    w.booties_score                                AS booties_score,
    w.geofence_score                                AS geofence_score,
    w.NPS_score                                AS NPS_score,
	w.overall_score                                AS overall_score
FROM with_overall w
LEFT JOIN caching.FCT_TEMP_FC12regions reg ON reg.FC1 = w.fc1
WHERE w.deliveries >= 1;
