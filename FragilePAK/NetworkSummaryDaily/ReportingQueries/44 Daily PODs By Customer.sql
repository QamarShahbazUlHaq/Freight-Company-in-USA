DECLARE @cols NVARCHAR(MAX);
DECLARE @query NVARCHAR(MAX);

-- Generate last 13 days
SELECT @cols = STRING_AGG(QUOTENAME(FORMAT(dt, 'ddd MM/dd')), ',')
WITHIN GROUP (ORDER BY dt DESC)
FROM (
    SELECT DATEADD(DAY, -n, CAST(GETDATE() AS DATE)) AS dt
    FROM (
        SELECT TOP 20 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.objects
    ) d
) x;

-- SAFE QUERY
SET @query = '
SELECT *
FROM 
(
    select [masterpartnername] as Orders, 
    FORMAT(TRY_CAST([delivery Date] AS DATE), ''ddd MM/dd'') AS OrderDate,
    cast(procount as int) as c 
    from   [cache].[FACT_NSD_Delivereis2]
    where [delivery Date]>= DATEADD(DAY, -21, GETDATE())
) src
PIVOT (
    SUM(C)
    FOR OrderDate IN (' + @cols + ')
) p
';

EXEC (@query);

 