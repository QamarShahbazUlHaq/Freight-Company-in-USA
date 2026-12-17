-- Custom SQL extracted from Tableau workbook: TransitMap
-- Project: KPIs   Workbook ID: 686aad76-a8cb-44fb-9269-e0c3cab5cba2
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: analysis_registeredorders (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
SELECT  sp.[ServiceProviderID] as FC
  
      ,[SPPhysicalCity]
      ,[SPPhysicalState]
      ,[SPPhysicalZip]
  FROM [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_ServiceProviders] sp

  join [OLD-SQL].TAGNET.dbo.tagnet_Geo_Zipcode2RouteSPN as ztr
  on ztr.ServiceProviderID = sp.ServiceProviderID

  where IsActiveForNewWork = 1
  and sp.ServiceProviderID <<>> ('ZFWD')

  group by sp.ServiceProviderID,
   [SPPhysicalCity]
      ,[SPPhysicalState]
      ,[SPPhysicalZip]

-- ===== [2] Data source: analysis_registeredorders (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
SELECT  sp.[ServiceProviderID] as FC
  
      ,[SPPhysicalCity]
      ,[SPPhysicalState]
      ,[SPPhysicalZip]
  FROM [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_ServiceProviders] sp

  join [OLD-SQL].TAGNET.dbo.tagnet_Geo_Zipcode2RouteSPN as ztr
  on ztr.ServiceProviderID = sp.ServiceProviderID

  where IsActiveForNewWork = 1
  and sp.ServiceProviderID <<>> ('ZFWD')

  group by sp.ServiceProviderID,
   [SPPhysicalCity]
      ,[SPPhysicalState]
      ,[SPPhysicalZip]

