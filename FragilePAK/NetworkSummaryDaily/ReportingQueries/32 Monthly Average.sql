DECLARE @cols NVARCHAR(MAX);
DECLARE @query NVARCHAR(MAX);

-- =========================
-- Build Pivot Columns (Months)
-- =========================
SELECT @cols = STRING_AGG(QUOTENAME(MonthLabel), ',')
WITHIN GROUP (ORDER BY MonthStart DESC)
FROM (
    SELECT DISTINCT
        DATEFROMPARTS(YEAR(dt), MONTH(dt), 1) AS MonthStart,
        FORMAT(DATEFROMPARTS(YEAR(dt), MONTH(dt), 1), 'MMM yyyy') AS MonthLabel
    FROM (
        SELECT DATEADD(MONTH, -n, CAST(GETDATE() AS DATE)) AS dt
        FROM (
            SELECT TOP (6)
                ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
            FROM sys.objects
        ) x
    ) d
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
        DATEFROMPARTS(YEAR(DateAdded), MONTH(DateAdded), 1) AS MonthStart,
        1 AS c
    FROM [cache].[FACT_NSD_Orders]
    WHERE DateAdded >= DATEADD(MONTH, -6, GETDATE())

    UNION ALL

    -- Onboards
    SELECT 
        ''Onboards'',
        TRY_CAST(Onboard AS DATE),
        DATEFROMPARTS(YEAR(TRY_CAST(Onboard AS DATE)), MONTH(TRY_CAST(Onboard AS DATE)), 1),
        1
    FROM [cache].[FACT_NSD_Orders]
    WHERE TRY_CAST(Onboard AS DATE) >= DATEADD(MONTH, -6, GETDATE())

    UNION ALL

    -- Scheduled
    SELECT 
        ''Scheduled For Future Date'',
        TRY_CAST([date] AS DATE),
        DATEFROMPARTS(YEAR(TRY_CAST([date] AS DATE)), MONTH(TRY_CAST([date] AS DATE)), 1),
        Orders
    FROM [cache].[FACT_NSD_Scheduling]
    WHERE [date] >= DATEADD(MONTH, -6, GETDATE())

    UNION ALL

    -- Out for Delivery
    SELECT 
        ''Out for Delivery'',
        TRY_CAST(EventDate AS DATE),
        DATEFROMPARTS(YEAR(TRY_CAST(EventDate AS DATE)), MONTH(TRY_CAST(EventDate AS DATE)), 1),
        1
    FROM [cache].[FACT_NSD_Resource]
    WHERE EventDate >= DATEADD(MONTH, -6, GETDATE())

    UNION ALL

    -- PODs
    SELECT 
        ''PODs Entered'',
        TRY_CAST([Delivery Date] AS DATE),
        DATEFROMPARTS(YEAR(TRY_CAST([Delivery Date] AS DATE)), MONTH(TRY_CAST([Delivery Date] AS DATE)), 1),
        ProCount
    FROM [cache].[FACT_NSD_Deliveries]
    WHERE [Delivery Date] >= DATEADD(MONTH, -6, GETDATE())
),

Agg AS (
    SELECT 
        Orders,
        FORMAT(MonthStart, ''MMM yyyy'') AS OrderDate,
        CAST(
            ROUND(
                SUM(c) * 1.0 / 
                NULLIF(COUNT(DISTINCT CASE 
                    WHEN DATEPART(WEEKDAY, DayDate) NOT IN (1,7) 
                    THEN DayDate 
                END), 0),
            0) 
        AS INT) AS AvgValue
    FROM Base
    WHERE DayDate IS NOT NULL
    GROUP BY Orders, MonthStart
)

SELECT *
FROM Agg
PIVOT (
    MAX(AvgValue)
    FOR OrderDate IN (' + @cols + ')
) p;
';

EXEC (@query);