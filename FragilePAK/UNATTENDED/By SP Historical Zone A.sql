WITH weeks AS (
    SELECT -1 AS wk
    UNION ALL SELECT 0
    UNION ALL SELECT 1
    UNION ALL SELECT 2
    UNION ALL SELECT 3
    UNION ALL SELECT 4
    UNION ALL SELECT 5
    UNION ALL SELECT 6
    UNION ALL SELECT 7
    UNION ALL SELECT 8
)
,week_ranges AS (
    SELECT
        wk,
        DATEADD(DAY, -((DATEPART(WEEKDAY, GETDATE()) % 7) + 6) - (wk * 7), CAST(GETDATE() AS DATE)) AS StartDate,
        DATEADD(DAY, -((DATEPART(WEEKDAY, GETDATE()) % 7)) - (wk * 7), CAST(GETDATE() AS DATE))     AS EndDate
    FROM weeks
), base AS (
SELECT
    w.wk,
    d.[service provider],
    d.[FCP Transit] AS FM_Transit
FROM dbo.FCT_DELIVERIES_AND_APPROVED d
JOIN week_ranges w
    ON d.Delivered >= w.StartDate
   AND d.Delivered <=  w.EndDate
   AND ZONE='A'
WHERE d.[service level] = 'Unattended'
), agg AS (
SELECT
    [service provider],
    wk,
    AVG(cast(FM_Transit as decimal(10,2))) AS FM_Transit
FROM base
GROUP BY [service provider], wk
)
select [service provider],
W0,
W1,
W2,
W3,
W4,
W5,
W6,
W7,
W8

FROM 
( 
    -- 🔹 Start Date row
    SELECT 
        0 AS SortOrder,
        'Start Date ' AS [service provider],

        MAX(CASE WHEN wk = -1 THEN CAST(StartDate as VARCHAR(100)) END) W0,
        MAX(CASE WHEN wk = 0 THEN CAST(StartDate as VARCHAR(100)) END) W1,
        MAX(CASE WHEN wk = 1 THEN CAST(StartDate as VARCHAR(100)) END) W2,
        MAX(CASE WHEN wk = 2 THEN CAST(StartDate as VARCHAR(100)) END) W3,
        MAX(CASE WHEN wk = 3 THEN CAST(StartDate as VARCHAR(100)) END) W4,
        MAX(CASE WHEN wk = 4 THEN CAST(StartDate as VARCHAR(100)) END) W5,
        MAX(CASE WHEN wk = 5 THEN CAST(StartDate as VARCHAR(100)) END) W6,
        MAX(CASE WHEN wk = 6 THEN CAST(StartDate as VARCHAR(100)) END) W7,
        MAX(CASE WHEN wk = 7 THEN CAST(StartDate as VARCHAR(100)) END) W8
    FROM week_ranges

    UNION ALL

    -- 🔹 End Date row
    SELECT 
        1,
        'End Date',

        MAX(CASE WHEN wk = -1 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 0 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 1 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 2 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 3 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 4 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 5 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 7 THEN CAST(EndDate as VARCHAR(100)) END),
        MAX(CASE WHEN wk = 8 THEN CAST(EndDate as VARCHAR(100)) END)
    FROM week_ranges

    UNION ALL
     SELECT 
        2,
        'Total',
        CAST(Wk_0 as VARCHAR(100)) , 
        CAST(Wk_1 as VARCHAR(100)) ,
        CAST(Wk_2 as VARCHAR(100)) , 
        CAST(Wk_3 as VARCHAR(100)) , 
        CAST(Wk_4 as VARCHAR(100)) , 
        CAST(Wk_5 as VARCHAR(100)) , 
        CAST(Wk_6 as VARCHAR(100)) , 
        CAST(Wk_7 as VARCHAR(100)) , 
        CAST(Wk_8 as VARCHAR(100)) 
    FROM (
       SELECT 
    AVG(CASE WHEN wk = -1 THEN FM_TRANSIT END) Wk_0,
    AVG(CASE WHEN wk = 0 THEN FM_TRANSIT END) Wk_1,
    AVG(CASE WHEN wk = 1 THEN FM_TRANSIT END) Wk_2,
    AVG(CASE WHEN wk = 2 THEN FM_TRANSIT END) Wk_3,
    AVG(CASE WHEN wk = 3 THEN FM_TRANSIT END) Wk_4,
    AVG(CASE WHEN wk = 4 THEN FM_TRANSIT END) Wk_5,
    AVG(CASE WHEN wk = 5 THEN FM_TRANSIT END) Wk_6,
    AVG(CASE WHEN wk = 6 THEN FM_TRANSIT END) Wk_7,
    AVG(CASE WHEN wk = 7 THEN FM_TRANSIT END) Wk_8
    FROM agg
    ) X
     UNION ALL
     -- 🔹 Your main data (providers + total)
    SELECT 
        3,
        [service provider],
        CAST(Wk_0 as VARCHAR(100)) , 
        CAST(Wk_1 as VARCHAR(100)) ,
        CAST(Wk_2 as VARCHAR(100)) , 
        CAST(Wk_3 as VARCHAR(100)) , 
        CAST(Wk_4 as VARCHAR(100)) , 
        CAST(Wk_5 as VARCHAR(100)) , 
        CAST(Wk_6 as VARCHAR(100)) , 
        CAST(Wk_7 as VARCHAR(100)) , 
        CAST(Wk_8 as VARCHAR(100)) 
    FROM (
       SELECT
       [service provider],
    AVG(CASE WHEN wk = -1 THEN FM_TRANSIT END) Wk_0,
    AVG(CASE WHEN wk = 0 THEN FM_TRANSIT END) Wk_1,
    AVG(CASE WHEN wk = 1 THEN FM_TRANSIT END) Wk_2,
    AVG(CASE WHEN wk = 2 THEN FM_TRANSIT END) Wk_3,
    AVG(CASE WHEN wk = 3 THEN FM_TRANSIT END) Wk_4,
    AVG(CASE WHEN wk = 4 THEN FM_TRANSIT END) Wk_5,
    AVG(CASE WHEN wk = 5 THEN FM_TRANSIT END) Wk_6,
    AVG(CASE WHEN wk = 6 THEN FM_TRANSIT END) Wk_7,
    AVG(CASE WHEN wk = 7 THEN FM_TRANSIT END) Wk_8
    FROM agg
    group by [service provider]
    ) X
) final
ORDER BY SortOrder, [service provider];