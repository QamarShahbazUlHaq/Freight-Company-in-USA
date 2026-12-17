DECLARE @cols NVARCHAR(MAX);
DECLARE @query NVARCHAR(MAX);

-- =========================
-- Build Pivot Columns (Week Ending Date)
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

    -- ================= Registered =================
    SELECT 
        ''Registered'' AS Orders,
        FORMAT(WeekEnd, ''dd MMM'') AS OrderDate,
        1 AS c
    FROM (
        SELECT DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', CAST(DateAdded AS DATE)) % 7)), CAST(DateAdded AS DATE))
        ) AS WeekEnd
        FROM [cache].[FACT_NSD_Orders]
        WHERE DateAdded >= DATEADD(DAY, -133, GETDATE())
    ) a

    UNION ALL

    -- ================= Onboards =================
    SELECT 
        ''Onboards'',
        FORMAT(WeekEnd, ''dd MMM''),
        1
    FROM (
        SELECT DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST(Onboard AS DATE)) % 7)), TRY_CAST(Onboard AS DATE))
        ) AS WeekEnd
        FROM [cache].[FACT_NSD_Orders]
        WHERE TRY_CAST(Onboard AS DATE) >= DATEADD(DAY, -133, GETDATE())
    ) a

    UNION ALL

    -- ================= Scheduled =================
    SELECT 
        ''Scheduled For Future Date'',
        FORMAT(WeekEnd, ''dd MMM''),
        Orders
    FROM (
        SELECT DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST([date] AS DATE)) % 7)), TRY_CAST([date] AS DATE))
        ) AS WeekEnd,
        Orders
        FROM [cache].[FACT_NSD_Scheduling]
        WHERE [date] >= DATEADD(DAY, -133, GETDATE())
    ) a

    UNION ALL

    -- ================= Out for Delivery =================
    SELECT 
        ''Out for Delivery'',
        FORMAT(WeekEnd, ''dd MMM''),
        1
    FROM (
        SELECT DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST(EventDate AS DATE)) % 7)), TRY_CAST(EventDate AS DATE))
        ) AS WeekEnd
        FROM [cache].[FACT_NSD_Resource]
        WHERE EventDate >= DATEADD(DAY, -133, GETDATE())
    ) a

    UNION ALL

    -- ================= PODs Entered =================
    SELECT 
        ''PODs Entered'',
        FORMAT(WeekEnd, ''dd MMM''),
        ProCount
    FROM (
        SELECT DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', TRY_CAST([Delivery Date] AS DATE)) % 7)), TRY_CAST([Delivery Date] AS DATE))
        ) AS WeekEnd,
        ProCount
        FROM [cache].[FACT_NSD_Deliveries]
        WHERE [Delivery Date] >= DATEADD(DAY, -133, GETDATE())
    ) a
)

SELECT *
FROM Base
PIVOT (
    SUM(c)
    FOR OrderDate IN (' + @cols + ')
) p;
';

EXEC (@query);