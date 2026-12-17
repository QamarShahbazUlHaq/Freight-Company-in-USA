-- ============================================================================
-- Scorecard Booties / Gloves tab — one row per SP per ISO week (Mon-Sun).
-- Source: dbo.vw_tagnet_BootiesGloves (SQL001 view; 150-day lookback built in).
-- Region is joined in Node (cross-pool with SQL002.cache.FC12regions).
-- Effective date = COALESCE(DLDate, PUDate).
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

;WITH bg AS (
    SELECT
        serviceproviderid                                                 AS service_provider_id,
        partnerprimaryorderid,
        hasbooties,
        hasgloves,
        ValidFlag,
        COALESCE(CAST(DLDate AS date), CAST(PUDate AS date))              AS effective_date
    FROM dbo.vw_tagnet_BootiesGloves
),
windowed AS (
    SELECT *
    FROM bg
    WHERE effective_date BETWEEN @WeekStartingDate AND @WeekEndingDate
),
agg AS (
    SELECT
        service_provider_id,
        COUNT(DISTINCT partnerprimaryorderid)                                                         AS total_pro,
        COUNT(DISTINCT CASE WHEN hasbooties = 1 THEN partnerprimaryorderid END)                       AS booties_count,
        COUNT(DISTINCT CASE WHEN hasgloves = 1 THEN partnerprimaryorderid END)                        AS gloves_count,
        COUNT(DISTINCT CASE WHEN ValidFlag = 1 THEN partnerprimaryorderid END)                        AS valid_count
    FROM windowed
    GROUP BY service_provider_id
)
SELECT
    @WeekStartingDate                                                                                 AS week_starting_date,
    @WeekEndingDate                                                                                   AS week_ending_date,
    a.service_provider_id                                                                             AS service_provider_id,
    CAST(NULL AS varchar(50))                                                                         AS region,   -- filled in Node
    a.total_pro                                                                                       AS total_pro,
    a.booties_count                                                                                   AS booties_count,
    a.gloves_count                                                                                    AS gloves_count,
    a.valid_count                                                                                     AS valid_count,
    CASE WHEN a.total_pro = 0 THEN NULL
         ELSE CAST(a.booties_count * 1.0 / a.total_pro AS decimal(9,6))
    END                                                                                               AS pct_booties,
    CASE WHEN a.total_pro = 0 THEN NULL
         ELSE CAST(a.gloves_count * 1.0 / a.total_pro AS decimal(9,6))
    END                                                                                               AS pct_gloves,
    CASE WHEN a.total_pro = 0 THEN NULL
         ELSE CAST(a.valid_count * 1.0 / a.total_pro AS decimal(9,6))
    END                                                                                               AS pct_valid
FROM agg a;
