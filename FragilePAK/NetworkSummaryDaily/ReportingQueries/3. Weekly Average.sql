DECLARE @cols NVARCHAR(MAX);
DECLARE @query NVARCHAR(MAX);

-- =========================
-- Build Pivot Columns
-- =========================
SELECT @cols = STRING_AGG(QUOTENAME(WeekEndLabel), ',')
WITHIN GROUP (ORDER BY WeekEnd DESC)
FROM (
    SELECT DISTINCT
        WeekEnd,
        FORMAT(WeekEnd, 'dd MMM') AS WeekEndLabel
    FROM (
        SELECT 
            DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, '19000106', dt) % 7)), dt)
            ) AS WeekEnd
        FROM (
            SELECT DATEADD(DAY, -n, CAST(GETDATE() AS DATE)) AS dt
            FROM (
                SELECT TOP (19 * 7)
                    ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
                FROM sys.objects
            ) x
        ) d
    ) w
) s;

-- =========================
-- MAIN QUERY
-- =========================
SET @query = '
WITH Base AS (

    -- Registered
    SELECT 
        ''Registered'' AS Orders,
        CAST(DateAdded AS DATE) AS DayDate,
        DATEADD(DAY, 6, DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', CAST(DateAdded AS DATE)) % 7)), CAST(DateAdded AS DATE))) AS WeekEnd,
        1 AS c
    FROM [cache].[FACT_NSD_Orders]
    WHERE DateAdded >= DATEADD(DAY, -133, GETDATE())

    UNION ALL

    -- Onboards
    SELECT 
        ''Onboards'',
        TRY_CAST(Onboard AS DATE),
        DATEADD(DAY, 6, DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST(Onboard AS DATE)) % 7)), TRY_CAST(Onboard AS DATE))),
        1
    FROM [cache].[FACT_NSD_Orders]
    WHERE TRY_CAST(Onboard AS DATE) >= DATEADD(DAY, -133, GETDATE())

    UNION ALL

    -- Scheduled
    SELECT 
        ''Scheduled For Future Date'',
        TRY_CAST([date] AS DATE),
        DATEADD(DAY, 6, DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST([date] AS DATE)) % 7)), TRY_CAST([date] AS DATE))),
        Orders
    FROM [cache].[FACT_NSD_Scheduling]
    WHERE [date] >= DATEADD(DAY, -133, GETDATE())

    UNION ALL

    -- Out for Delivery
    SELECT 
        ''Out for Delivery'',
        TRY_CAST(EventDate AS DATE),
        DATEADD(DAY, 6, DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST(EventDate AS DATE)) % 7)), TRY_CAST(EventDate AS DATE))),
        1
    FROM [cache].[FACT_NSD_Resource]
    WHERE EventDate >= DATEADD(DAY, -133, GETDATE())

    UNION ALL

    -- PODs
    SELECT 
        ''PODs Entered'',
        TRY_CAST([Delivery Date] AS DATE),
        DATEADD(DAY, 6, DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST([Delivery Date] AS DATE)) % 7)), TRY_CAST([Delivery Date] AS DATE))),
        ProCount
    FROM [cache].[FACT_NSD_Deliveries]
    WHERE [Delivery Date] >= DATEADD(DAY, -133, GETDATE())
),

Agg AS (
    SELECT 
        Orders,
        FORMAT(WeekEnd, ''dd MMM'') AS OrderDate,
CAST(ROUND(SUM(c) * 1.0 / 5, 0) AS INT) AS AvgValue    FROM Base
    WHERE DayDate IS NOT NULL
    GROUP BY Orders, WeekEnd
)

SELECT *
FROM Agg
PIVOT (
    MAX(AvgValue)
    FOR OrderDate IN (' + @cols + ')
) p;
';

EXEC (@query);