DECLARE @cols NVARCHAR(MAX);
DECLARE @query NVARCHAR(MAX);

-- Generate last 90 days (formatted like: Wed 04/22)
SELECT @cols = STRING_AGG(QUOTENAME(FORMAT(dt, 'ddd MM/dd')), ',')
WITHIN GROUP (ORDER BY dt DESC)
FROM (
    SELECT DATEADD(DAY, -n, CAST(GETDATE() AS DATE)) AS dt
    FROM (
        SELECT TOP 20 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.objects
    ) d
) x;

-- Build dynamic query
SET @query = '
SELECT *
FROM (
    SELECT 
        o.MasterName,
        FORMAT(TRY_CAST(o.Onboard AS DATE), ''ddd MM/dd'') AS OrderDate
    FROM [cache].[FACT_NSD_Orders] o
    WHERE TRY_CAST(o.Onboard AS DATE) >= DATEADD(DAY, -21, GETDATE())
) src
PIVOT (
    COUNT(OrderDate)
    FOR OrderDate IN (' + @cols + ')
) p
ORDER BY MasterName;
';

EXEC (@query);