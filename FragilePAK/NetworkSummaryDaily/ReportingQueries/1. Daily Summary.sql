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
    SELECT 
        ''Registered'' as Orders,
        FORMAT(CAST(o.DateAdded AS DATE), ''ddd MM/dd'') AS OrderDate,
        1 as c 
    FROM [cache].[FACT_NSD_Orders] o
    WHERE o.DateAdded >= DATEADD(DAY, -21, GETDATE())

    UNION ALL

    SELECT 
        ''Onboards'' as Orders,
        FORMAT(TRY_CAST(o.Onboard AS DATE), ''ddd MM/dd'') AS OrderDate,
        1 as c 
    FROM [cache].[FACT_NSD_Orders] o
    WHERE TRY_CAST(o.Onboard AS DATE) >= DATEADD(DAY, -21, GETDATE())

    UNION ALL 
    
    select ''Scheduled For Future Date'' as Orders, 
    FORMAT(TRY_CAST([date] AS DATE), ''ddd MM/dd'') AS OrderDate,
        Orders as c 
    from   [cache].[FACT_NSD_Scheduling] 
    where date>= DATEADD(DAY, -21, GETDATE())

    UNION ALL 
    
    select ''Out for Delivery'' as Orders, 
    FORMAT(TRY_CAST([EventDate] AS DATE), ''ddd MM/dd'') AS OrderDate,
        1 as c 
    from   [cache].[FACT_NSD_Resource] 
    where EventDate>= DATEADD(DAY, -21, GETDATE())

    UNION ALL 
    
    select ''PODs Entered'' as Orders, 
    FORMAT(TRY_CAST([Delivery Date] AS DATE), ''ddd MM/dd'') AS OrderDate,
       ProCount as c 
    from   [cache].[FACT_NSD_Deliveries] 
    where [Delivery Date]>= DATEADD(DAY, -21, GETDATE())
) src
PIVOT (
    SUM(C)
    FOR OrderDate IN (' + @cols + ')
) p
';

EXEC (@query);