IF OBJECT_ID('tempdb..#FCT_NQR_BASE2') IS NOT NULL 
        DROP TABLE #FCT_NQR_BASE2;

SELECT 
  f.*,
  CoalescE(CASE 
    WHEN F.[RE Date] IS NULL OR CAST(F.[RE Date] AS VARCHAR) IN ('NULL', '') THEN (
      SELECT SUM(C.isweekday)
      FROM enum.Calendar C
      WHERE C.date > CAST(F.[Pickup Ready] AS DATE)
        AND C.date <= CAST(F.[RE Date] AS DATE)
    )
    ELSE (
      SELECT SUM(C.isweekday)
      FROM enum.Calendar C
      WHERE C.date > CAST(F.[Pickup Ready] AS DATE)
        AND C.date <= CAST(F.[Onboard] AS DATE)
    )
  END,0) AS Pickup2,
 Coalesce(
  CASE 
    WHEN (
      F.[Customer] = 'LEISURE TIME PRODUCTS'
      AND C1.[weekdaynumber] IN (1, 7) -- Pickup is weekend
    ) THEN 
      CASE 
        WHEN (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        ) < 0 THEN 0
        ELSE (
          SELECT SUM(C.isweekday) - 1
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        )
      END
    WHEN (
      F.[Customer] = 'LEISURE TIME PRODUCTS'
    ) THEN 
      CASE 
        WHEN (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        ) < 0 THEN 0
        ELSE (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        )
      END

    ELSE 
      CASE 
        WHEN (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Onboard] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        ) < 0 THEN 0
        ELSE (
          SELECT SUM(C.isweekday) - 
            CASE WHEN C2.[weekdaynumber] IN (1,7) THEN 1 ELSE 0 END
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Onboard] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        )
      END
  END,0) AS [LineHaul Transit],
  (
    SELECT SUM(C.isweekday)
    FROM enum.Calendar C
    WHERE C.date > CAST(F.[RE Date] AS DATE)
      AND C.date <= CAST(F.[Delivered] AS DATE)
  ) AS [FCP Transit]
into #FCT_NQR_BASE2
FROM dbo.FCT_NQR_BASE F
LEFT JOIN enum.Calendar C1 ON CAST(F.[Pickup] AS DATE) = C1.date
LEFT JOIN enum.Calendar C2 ON CAST(F.[Onboard] AS DATE) = C2.date;


IF OBJECT_ID('tempdb..#FCT_NQR_BASE3') IS NOT NULL 
        DROP TABLE #FCT_NQR_BASE3;
		
select f.*,coalesce( CASE 
    WHEN f.[LineHaul Transit] <= 0 THEN f.[FCP Transit]
    
    ELSE (
        SELECT 
            CASE 
                WHEN WorkdayCount < 0 THEN AltWorkdayCount + 1
                ELSE WorkdayCount
            END
        FROM (
            SELECT 
                f.[Service Provider],
                f.[Pickup],
                f.[Onboard],
                f.[RE Date],
                f.[Delivered],
                
                CASE 
                    WHEN f.[Service Provider] = 'LEISURE TIME PRODUCTS' 
                         AND DATENAME(WEEKDAY, f.[Pickup]) IN ('Saturday', 'Sunday')
                    THEN (
                        SELECT COUNT(*) - 1
                        FROM enum.Calendar c
                        WHERE c.date > CAST(f.[Pickup] AS DATE)
                          AND c.date <= CAST(f.[RE Date] AS DATE)
                          AND c.isweekday = 1
                    )
                    WHEN DATENAME(WEEKDAY, f.[Onboard]) IN ('Saturday', 'Sunday')
                    THEN (
                        SELECT COUNT(*) - 1
                        FROM enum.Calendar c
                        WHERE c.date > CAST(f.[Onboard] AS DATE)
                          AND c.date <= CAST(f.[RE Date] AS DATE)
                          AND c.isweekday = 1
                    )
                    ELSE (
                        SELECT COUNT(*)
                        FROM enum.Calendar c
                        WHERE c.date > CAST(CASE WHEN f.[Service Provider] = 'LEISURE TIME PRODUCTS' THEN f.[Pickup] ELSE f.[Onboard] END AS DATE)
                          AND c.date <= CAST(f.[RE Date] AS DATE)
                          AND c.isweekday = 1
                    )
                END AS WorkdayCount,
                
                CASE 
                    WHEN DATENAME(WEEKDAY, CASE WHEN f.[Service Provider] = 'LEISURE TIME PRODUCTS' THEN f.[Pickup] ELSE f.[Onboard] END) IN ('Saturday', 'Sunday')
                    THEN (
                        SELECT COUNT(*) - 1
                        FROM enum.Calendar c
                        WHERE c.date > CAST(CASE WHEN f.[Service Provider] = 'LEISURE TIME PRODUCTS' THEN f.[Pickup] ELSE f.[Onboard] END AS DATE)
                          AND c.date <= CAST(f.[Delivered] AS DATE)
                          AND c.isweekday = 1
                    )
                    ELSE (
                        SELECT COUNT(*)
                        FROM enum.Calendar c
                        WHERE c.date > CAST(CASE WHEN f.[Service Provider] = 'LEISURE TIME PRODUCTS' THEN f.[Pickup] ELSE f.[Onboard] END AS DATE)
                          AND c.date <= CAST(f.[Delivered] AS DATE)
                          AND c.isweekday = 1
                    )
                END AS AltWorkdayCount
        ) t
    )END ,0) AS [Total Tansit]
	,coalesce(
 (
    SELECT SUM(C.isweekday)
    FROM enum.Calendar C
    WHERE C.DATE > CAST(F.[RE Date] AS DATE)
      AND C.DATE <= CAST(F.[First Available FA] AS DATE)
      AND C.isweekday = 1
  ),0) AS [RE-FA],
  CASE 
    WHEN F.[LineHaul Transit] <= 0 THEN F.[FCP Transit]
    
    ELSE
      CASE 
        -- Determine the starting point based on Service Provider
        WHEN F.[Service Provider] = 'LEISURE TIME PRODUCTS' THEN
          CASE 
            WHEN C1.weekdaynumber IN (1,7) THEN
              -- If [Pickup] is weekend, subtract 1 from calendar days between Pickup and RE Date
              CASE 
                WHEN (
                  SELECT COUNT(*)
                  FROM enum.Calendar C
                  WHERE C.date > CAST(F.[Pickup] AS DATE)
                    AND C.date <= CAST(F.[RE Date] AS DATE)
                    AND c.isweekday = 1
                ) < 0 THEN
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Pickup] AS DATE)
                      AND C.date <= CAST(F.[Delivered] AS DATE)
                      AND c.isweekday = 1
                  ) + 1
                ELSE
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Pickup] AS DATE)
                      AND C.date <= CAST(F.[First Available FA] AS DATE)
                      AND c.isweekday = 1
                  ) - 1
              END
            ELSE
              (
                SELECT COUNT(*)
                FROM enum.Calendar C
                WHERE C.date > CAST(F.[Pickup] AS DATE)
                  AND C.date <= CAST(F.[First Available FA] AS DATE)
                  AND c.isweekday = 1
              )
          END

        ELSE
          CASE 
            WHEN C2.weekdaynumber IN (1,7) THEN
              CASE 
                WHEN (
                  SELECT COUNT(*)
                  FROM enum.Calendar C
                  WHERE C.date > CAST(F.[Onboard] AS DATE)
                    AND C.date <= CAST(F.[RE Date] AS DATE)
                    AND c.isweekday = 1
                ) < 0 THEN
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Onboard] AS DATE)
                      AND C.date <= CAST(F.[Delivered] AS DATE)
                      AND c.isweekday = 1
                  ) + 1
                ELSE
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Onboard] AS DATE)
                      AND C.date <= CAST(F.[First Available FA] AS DATE)
                      AND c.isweekday = 1
                  ) - 1
              END
            ELSE
              (
                SELECT COUNT(*)
                FROM enum.Calendar C
                WHERE C.date > CAST(F.[Onboard] AS DATE)
                  AND C.date <= CAST(F.[First Available FA] AS DATE)
                  AND c.isweekday = 1
              )
          END
      END
  END AS [FA Total Transit]
    ,
  coalescE((
  SELECT SUM(C.isWeekday)
FROM enum.Calendar C
WHERE C.date > CAST(F.[RE Date] AS DATE)
  AND C.date <= CAST(F.[First Call] AS DATE)
),0) [First Contact Days]
,
 (
    ISNULL(F.[AC], 0) +
    ISNULL(F.[BP], 0) +
    ISNULL(F.[CC], 0) +
    ISNULL(F.[CI], 0) +
    ISNULL(F.[CP], 0) +
    ISNULL(F.[DA], 0) +
    ISNULL(F.[DF], 0) +
    ISNULL(F.[DR], 0) +
    ISNULL(F.[DS], 0) +
    ISNULL(F.[ED], 0) +
    ISNULL(F.[OH], 0) +
    ISNULL(F.[OS], 0) +
    ISNULL(F.[QP], 0) +
    ISNULL(F.[RA], 0) +
    ISNULL(F.[SR], 0) +
    ISNULL(F.[NR], 0) +       -- Column AZ
    ISNULL(F.[NA], 0) +
    ISNULL(F.[ST], 0) +
    ISNULL(F.[TB], 0) +
    ISNULL(F.[TS], 0) +
    ISNULL(F.[UP], 0) +
    ISNULL(F.[WD], 0) +
    ISNULL(F.[WI], 0) +
    ISNULL(F.[WS], 0)
  ) AS [Exceptions Count],
  
 (
    ISNULL(F.[AC], 0) +
    ISNULL(F.[BP], 0) +
    ISNULL(F.[CC], 0) +
    ISNULL(F.[CI], 0) +
    ISNULL(F.[CP], 0) +
    ISNULL(F.[OH], 0) +
    ISNULL(F.[QP], 0) +
    ISNULL(F.[RA], 0) +
    ISNULL(F.[ST], 0) +
    ISNULL(F.[TS], 0) +
    ISNULL(F.[UP], 0) +
    ISNULL(F.[WD], 0) +
    ISNULL(F.[WI], 0) +
    ISNULL(F.[DW], 0)
  ) AS     [Uncontrollable],
   (
    ISNULL(F.[DA], 0) +  -- AP
    ISNULL(F.[DF], 0) +  -- AQ
    ISNULL(F.[DR], 0) +  -- AR
    ISNULL(F.[OS], 0) +  -- AV
    ISNULL(F.[NR], 0) +  -- AY
    ISNULL(F.[TB], 0) +  -- BC
    ISNULL(F.[WS], 0)    -- BH
  ) as [Controllable],
 CASE 
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 75.0 OR TRY_CAST ( F.[Miles] as numeric) IS NULL THEN 'Local'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 300.0 THEN '75-300'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 600.0 THEN '301-600'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 900.0 THEN '601-900'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 1200.0 THEN '901-1200'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 1500.0 THEN '1201-1500'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 1800.0 THEN '1501-1800'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 2100.0 THEN '1801-2100'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 2400.0 THEN '2101-2400'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 2700.0 THEN '2401-2700'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 3000.0 THEN '2701-3000'
    WHEN TRY_CAST ( F.[Miles] as numeric) > 3000.0 THEN 'Over 3000'
  END AS [Range],
  CASE 
    WHEN 
      (F.[Q1] IN ('NULL', '#N/A') OR F.[Q1] IS NULL) AND
      (F.[Q2] IN ('NULL', '#N/A') OR F.[Q2] IS NULL) AND
      (F.[Q3] IN ('NULL', '#N/A') OR F.[Q3] IS NULL) AND
      (F.[Q4] IN ('NULL', '#N/A') OR F.[Q4] IS NULL) AND
      (F.[Q5] IN ('NULL', '#N/A') OR F.[Q5] IS NULL)
    THEN  'FALSE'
    ELSE 'TRUE'
  END AS [Survey],
  [Customer Name] as [CUSTOMER CLASS],
 
  CASE 
    WHEN TRY_CAST(F.[Scheduled For] AS FLOAT) IS NOT NULL 
      AND TRY_CAST(F.[Delivered] AS FLOAT) IS NOT NULL THEN
        CASE 
          WHEN FLOOR(CAST(F.[Scheduled For] AS FLOAT)) = FLOOR(CAST(F.[Delivered] AS FLOAT)) THEN 'TRUE'
          ELSE 'FALSE'
        END
    ELSE 'TRUE'  -- Matches Excel's IFERROR fallback to TRUE
  END AS [t/f],
  CASE
    WHEN CONVERT(DATE, F.[Delivered]) = CONVERT(DATE, F.[Scheduled For]) THEN
      CASE
        WHEN CAST(F.[Delivered] AS TIME) < TRY_CAST(F.[TimeWindowStart] AS TIME) THEN 'Early'
        WHEN CAST(F.[Delivered] AS TIME) > TRY_CAST(F.[TimeWindowEnd] AS TIME) THEN 'Late'
        ELSE 'OnTime'
      END
    ELSE 'Wrong Day'
  END AS [Time Window]
  
into #FCT_NQR_BASE3
from #FCT_NQR_BASE2 f
LEFT JOIN enum.Calendar C1 ON CAST(F.[Pickup] AS DATE) = C1.date
LEFT JOIN enum.Calendar C2 ON CAST(F.[Onboard] AS DATE) = C2.date;

delete from dbo.FCT_DELIVERIES_AND_APPROVED;
insert into dbo.FCT_DELIVERIES_AND_APPROVED
SELECT 
  F.*,
  CASE 
    WHEN F.[CUSTOMER CLASS] = 'Tempur-Sealy' THEN
      CASE 
        WHEN TRY_CAST(F.[Miles] AS FLOAT) <= 75 THEN 'Zone-1'
        WHEN TRY_CAST(F.[Miles] AS FLOAT) <= 150 THEN 'Zone-2'
        WHEN TRY_CAST(F.[Miles] AS FLOAT) >= 151 THEN 'Zone-3'
        ELSE 'Unknown'
      END
    ELSE 'Not Tempur-Sealy'
  END AS [TempurZone]
-- into dbo.FCT_DELIVERIES_AND_APPROVED
FROM #FCT_NQR_BASE3 F
ORDER BY F.[pro number];


select * from dbo.FCT_DELIVERIES_AND_APPROVED