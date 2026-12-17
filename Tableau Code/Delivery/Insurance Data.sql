-- Custom SQL extracted from Tableau workbook: Insurance Data
-- Project: Delivery   Workbook ID: d6a93c72-4c56-4c9c-a0f5-54a0ca897abe
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT  fcs.[ServiceProviderID]
      ,[SPLongName]
      ,[SPShortName]
      ,[SPPhysicalAddress]
      ,[SPPhysicalAddress2]
      ,[SPPhysicalCity]
      ,[SPPhysicalState]
      ,[SPPhysicalZip]
      ,[SPSiteContact]
      ,[SPSitePhone]
      ,[SPSiteEmail]
      ,[SPMailingName]
      ,[SPMailingAddress]
      ,[SPMailingAddress2]
      ,[SPMailingCity]
      ,[SPMailingState]
      ,[SPMailingZip]
      ,[SPMailingContact]
      ,[SPMailingPhone]
      ,[SPMailingEmail]
      ,[ManagementGroup]
      ,[SPTimezone]
      ,[NearestAirportCode]
      ,[IsActiveForITS]
      ,[IsIDP]
      ,[MasterSPCode]
      ,[IsActiveApplianceInstall]
      ,[IsActiveDoi]
 ,ins1.ExpirationDate [Commercial General Liability]
 ,ins2.ExpirationDate [Commercial Automobile Liability]
 ,ins3.ExpirationDate [Workers' Compensation]
 ,ins4.ExpirationDate [Umbrella and/or Excess Liability]
 ,ins5.ExpirationDate [Motor Truck Cargo and Warehouse Legal Liability]
  FROM [tagnet].[dbo].[tagnet_AppointmentSPN_ServiceProviders] fcs

  OUTER APPLY (SELECT TOP 1 *
  FROM [dbo].[tagnet_AppointmentSPN_ServiceProvider2Insurance] ins
  WHERE ins.ServiceProviderId = fcs.ServiceProviderID
  AND ins.InsuranceId = 1
  ORDER BY ExpirationDate DESC) ins1

  OUTER APPLY (SELECT TOP 1 *
  FROM [dbo].[tagnet_AppointmentSPN_ServiceProvider2Insurance] ins
  WHERE ins.ServiceProviderId = fcs.ServiceProviderID
  AND ins.InsuranceId = 2
  ORDER BY ExpirationDate DESC) ins2

  OUTER APPLY (SELECT TOP 1 *
  FROM [dbo].[tagnet_AppointmentSPN_ServiceProvider2Insurance] ins
  WHERE ins.ServiceProviderId = fcs.ServiceProviderID
  AND ins.InsuranceId = 3
  ORDER BY ExpirationDate DESC) ins3

  OUTER APPLY (SELECT TOP 1 *
  FROM [dbo].[tagnet_AppointmentSPN_ServiceProvider2Insurance] ins
  WHERE ins.ServiceProviderId = fcs.ServiceProviderID
  AND ins.InsuranceId = 4
  ORDER BY ExpirationDate DESC) ins4

  OUTER APPLY (SELECT TOP 1 *
  FROM [dbo].[tagnet_AppointmentSPN_ServiceProvider2Insurance] ins
  WHERE ins.ServiceProviderId = fcs.ServiceProviderID
  AND ins.InsuranceId = 5
  ORDER BY ExpirationDate DESC) ins5

