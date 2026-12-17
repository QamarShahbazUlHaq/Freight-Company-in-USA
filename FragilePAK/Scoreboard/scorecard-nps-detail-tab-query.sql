-- ============================================================================
-- Scorecard NPS (Detailed) — row-level survey responses, trailing 14 days ending @SnapshotDate
-- Source: cache.NPS_Data + cache.FC12regions
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @from date = DATEADD(day, -14, @SnapshotDate);
DECLARE @to   date = @SnapshotDate;

SELECT
    n.PartnerPrimaryOrderID                                 AS partner_primary_order_id,
    CAST(n.EventResourceDate AS date)                       AS event_resource_date,
    n.PartnerName                                           AS partner_name,
    reg.Region                                              AS region,
    n.Jobtype                                               AS jobtype,
    n.DLActualarrive                                        AS dl_actualarrive,
    n.ServiceLevel                                          AS service_level,
    n.ServiceProviderID                                     AS service_provider_id,
    CAST(n.DriverUsername AS varchar(255))                  AS driver_username,
    n.OrderStatus                                           AS order_status,
    ISNULL(n.[Option], 0)                                   AS response_option,
    n.Classification                                        AS classification,
    CASE n.Classification
        WHEN -1 THEN 'Detractor'
        WHEN  0 THEN 'Passive'
        WHEN  1 THEN 'Promoter'
        ELSE NULL
    END                                                     AS classification_label
FROM   caching.FCT_TEMP_Scorecard_NPS_Data n
LEFT JOIN ccaching.FCT_TEMP_FC12regions reg
       ON reg.FC1 = n.ServiceProviderID
WHERE    n.ServiceProviderID NOT IN ('ZZLCL', 'AP999')
  AND  n.PartnerPrimaryOrderID IS NOT NULL
  AND  n.EventResourceDate IS NOT NULL;
