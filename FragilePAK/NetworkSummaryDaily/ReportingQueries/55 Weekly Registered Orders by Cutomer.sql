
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
        MasterName,
        FORMAT(WeekEnd, ''dd MMM'') AS OrderDate,
        1 AS c
    FROM 
    (
        SELECT 
        MasterName, 
        DATEADD(DAY, 6,
                DATEADD(DAY, -((DATEDIFF(DAY, ''19000106'', CAST(DateAdded AS DATE)) % 7)), CAST(DateAdded AS DATE))
        ) AS WeekEnd
        FROM [cache].[FACT_NSD_Orders] 
        WHERE DateAdded >= DATEADD(DAY, -133, GETDATE())
    ) a
)

SELECT *
FROM Base
PIVOT (
    SUM(c)
    FOR OrderDate IN (' + @cols + ')
) p
ORDER BY MasterName;

';

EXEC (@query);