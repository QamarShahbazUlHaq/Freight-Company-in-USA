-- ============================================================================
-- Scorecard Booties / Gloves (Detailed) — row-level, trailing 14 days ending @SnapshotDate
-- Source: dbo.vw_tagnet_BootiesGloves (SQL001).
-- Region is joined in Node (cross-pool) — omit here.
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @from date = DATEADD(day, -14, @SnapshotDate);
DECLARE @to   date = @SnapshotDate;

SELECT
    v.partnerprimaryorderid                                          AS partner_primary_order_id,
    v.documentid                                                     AS document_id,
    v.serviceproviderid                                              AS service_provider_id,
    CAST(NULL AS varchar(50))                                        AS region,          -- filled in Node
    v.driverusername                                                 AS driver_username,
    v.jobtype                                                        AS jobtype,
    v.surveyanswer                                                   AS survey_answer,
    v.hasbooties                                                     AS has_booties,
    v.hasgloves                                                      AS has_gloves,
    v.ValidFlag                                                      AS valid_flag,
    v.DLDate                                                         AS dl_date,
    v.PUDate                                                         AS pu_date,
    v.documenturl                                                    AS document_url
FROM dbo.vw_tagnet_BootiesGloves v
WHERE
    (CAST(v.DLDate AS date) BETWEEN @from AND @to
     OR CAST(v.PUDate AS date) BETWEEN @from AND @to)
  AND v.documentid IS NOT NULL;
