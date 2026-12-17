-- Custom SQL extracted from Tableau workbook: HNRY Zip By Zone and Miles 
-- Project: KPIs   Workbook ID: acfc2e75-e7e1-491d-aed8-2c1478318918
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT  spn.SPPhysicalZip, CityName, spn.SPPhysicalState as State,  spn.ServiceProviderID, CONCAT('FragilePAK_', spn.ServiceProviderID) as FCPCOde, Destination_Zipcode, [Zone] FROM tagnet_Geo_Zipcode2RouteSPN z2r
CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone WHERE Destination_Zipcode = z2r.Zipcode AND PartnerID = 2) z2z
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID
WHERE z2r.IsActiveForNewWork = 1

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT  spn.SPPhysicalZip, CityName, spn.SPPhysicalState as State,  spn.ServiceProviderID, CONCAT('FragilePAK_', spn.ServiceProviderID) as FCPCOde, Destination_Zipcode, [Zone] FROM tagnet_Geo_Zipcode2RouteSPN z2r
CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone WHERE Destination_Zipcode = z2r.Zipcode AND PartnerID = 2) z2z
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID
WHERE z2r.IsActiveForNewWork = 1

