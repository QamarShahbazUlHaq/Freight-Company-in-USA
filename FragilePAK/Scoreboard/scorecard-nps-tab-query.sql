-- ============================================================================
-- Scorecard NPS Score tab — one row per SP per ISO week (Mon-Sun).
-- Classifications: -1 = Detractor, 0 = Passive, +1 = Promoter
-- NPS = SUM(Classification) / COUNT(*) * 100 (range -100..100)
-- ============================================================================
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DECLARE @today date = CAST(GETDATE() AS date);
DECLARE @week_end_ideal date = DATEADD(day, 6, @WeekStartingDate);
DECLARE @WeekEndingDate date = CASE WHEN @week_end_ideal < @today THEN @week_end_ideal ELSE @today END;

;WITH nps AS (
    SELECT
        ServiceProviderID                                       AS service_provider_id,
        Classification
    FROM cache.NPS_Data
    WHERE CAST(DLActualarrive AS date) BETWEEN @WeekStartingDate AND @WeekEndingDate
      AND ServiceProviderID NOT IN ('ZZLCL','AP999')
),
agg AS (
    SELECT
        service_provider_id,
        COUNT(*)                                                 AS survey_count,
        SUM(Classification)                                      AS class_sum,
        SUM(CASE WHEN Classification = -1 THEN 1 ELSE 0 END)     AS detractors,
        SUM(CASE WHEN Classification =  0 THEN 1 ELSE 0 END)     AS passives,
        SUM(CASE WHEN Classification =  1 THEN 1 ELSE 0 END)     AS promoters
    FROM nps
    GROUP BY service_provider_id
)
SELECT
    @WeekStartingDate                                            AS week_starting_date,
    @WeekEndingDate                                              AS week_ending_date,
    a.service_provider_id                                        AS service_provider_id,
    reg.Region                                                   AS region,
    a.survey_count                                               AS survey_count,
    CASE WHEN a.survey_count = 0 THEN NULL
         ELSE CAST((a.class_sum * 100.0) / a.survey_count AS decimal(10,2))
    END                                                          AS nps_score,
    a.detractors                                                 AS detractors,
    a.passives                                                   AS passives,
    a.promoters                                                  AS promoters
FROM agg a
LEFT JOIN cache.FC12regions reg ON reg.FC1 = a.service_provider_id;
