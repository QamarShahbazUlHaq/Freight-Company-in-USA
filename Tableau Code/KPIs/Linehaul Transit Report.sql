-- Custom SQL extracted from Tableau workbook: Linehaul Transit Report
-- Project: KPIs   Workbook ID: 54d9c264-e87c-4fe6-8758-9d053977e98a
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
         loadid.[LoadID]
          , [Origin]
          , [Destination]
            , load.LoadoutScan as [Last Loadout]
            , unload.unloadoutScan as [First Unload]
         , MIN(lh.PUactualarrive) [FirstLineHaul Depart]
         , MAX(lh.dlactualarrive)[LastLineHaul Arrive]
         ,      ( DATEDIFF(DAY, Min(lh.puactualarrive), load.loadoutscan )
				- DATEDIFF(WEEK, Min(lh.puactualarrive), load.loadoutscan) * 2
				- CASE 
					WHEN DATEPART(WEEKDAY,  Min(lh.puactualarrive)) in (1, 7) THEN 1 ELSE 0 END
				- CASE 
					WHEN DATEPART(WEEKDAY, load.loadoutscan) in (1, 7) THEN 1 ELSE 0 END

			)as [Number of Days Last Scan To Departure]

                 ,      ( DATEDIFF(DAY, unload.unloadoutscan, Max(lh.dlactualarrive))
				- DATEDIFF(WEEK, unload.unloadoutscan, Max(lh.dlactualarrive)) * 2
				- CASE 
					WHEN DATEPART(WEEKDAY, unload.unloadoutscan) in (1, 7) THEN 1 ELSE 0 END
				- CASE 
					WHEN DATEPART(WEEKDAY, Max(lh.dlactualarrive)) in (1, 7) THEN 1 ELSE 0 END

			)as [Number of Days Arrival to First Unload]

         ,      ( DATEDIFF(DAY, load.LoadoutScan, unload.unloadoutScan)
				- DATEDIFF(WEEK, load.LoadoutScan, unload.unloadoutScan) * 2
				- CASE 
					WHEN DATEPART(WEEKDAY, load.LoadoutScan) in (1, 7) THEN 1 ELSE 0 END
				- CASE 
					WHEN DATEPART(WEEKDAY, unload.unloadoutScan) in (1, 7) THEN 1 ELSE 0 END

			)as [Number of Days Last Scan to First Unload]



FROM dbo.tagnet_AppointmentSPN_LoadTracking loadid
    cross apply (
				SELECT top 1
					 MAX(ome.movementdate) LoadoutScan
				FROM tagnet_appointmentSPN_Orders o
					 JOIN dbo.tagnet_appointmentSPN_Ordermovementevents ome ON  o.Partnerreference2 = loadid.LoadID
																			AND ome.JobRecID = o.JobRecID
																			--AND loadid.LoadID = 'B230116-00069'
																			AND ome.movementcode = 'SetTruckLoad'
				 ) Load
    cross apply ( SELECT top 1
                         MIN(ome.movementdate) unloadoutScan
                   FROM tagnet_appointmentSPN_Orders o
					 JOIN dbo.tagnet_appointmentSPN_Ordermovementevents ome ON  o.Partnerreference2 = loadid.LoadID
																			AND ome.JobRecID = o.JobRecID
																			--AND loadid.LoadID = 'B230116-00069'
																			AND ome.movementcode = 'SetTruckUnload'
     ) Unload
    LEFT JOIN(
			SELECT PartnerReference2, puzipcode, PUActualArrive, DLActualArrive
			FROM dbo.tagnet_appointmentSPN_Orders
			WHERE jobtype = 'LINEHAUL'
			)
			lh
    ON lh.Partnerreference2 = loadid.LoadID
WHERE loadid.CreatedAt >>= '2022-08-01'

and   load.LoadoutScan is not null
 and   unload.unloadoutScan is not null
--AND loadid.LoadID = 'B230116-00069'
GROUP BY
          [LoadID]
         ,[MasterLoadID]
         ,[Origin]
         ,[Destination]
         ,load.LoadoutScan
        ,unload.unloadoutScan
         ,loadid.CreatedAt

