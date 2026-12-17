-- Custom SQL extracted from Tableau workbook: Ashley FragilePAK Zip List With Zones and Warehouse Information 
-- Project: KPIs   Workbook ID: f56cb427-f69f-45f0-9cac-bd178c8f9998
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT spn.SPPhysicalZip,
spn.ServiceProviderID,
z2r.Region,
z2r.Route,
spn.SPPhysicalState as State,
z2r.IsAirport,
z2r.IsMilitary,
'' as DriverNotes,
CityName,
IsActiveForNewWork,
IsActiveForCalendar,
Destination_Zipcode, [Zone]
FROM tagnet_Geo_Zipcode2RouteSPN z2r
CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone WHERE Destination_Zipcode = z2r.Zipcode AND PartnerID = 2) z2z
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID

where spn.serviceproviderID in ('AZ008', 'AZ018', 'CA032', 'CA066', 'CO009', 'CO014', 'IN014', 'KY007', 'KY012', 'ME003', 'MI006', 'NV002', 'OR001', 'OR012', 'OR013', 'OR015', 'UT010', 'WA021', 'WA023', 'WI012', 'WV001')

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT  spn.SPPhysicalZip, CityName, spn.SPPhysicalState as State,  spn.ServiceProviderID, CONCAT('FragilePAK_', spn.ServiceProviderID) as FCPCOde, Destination_Zipcode, [Zone] FROM tagnet_Geo_Zipcode2RouteSPN z2r
CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone WHERE Destination_Zipcode = z2r.Zipcode AND PartnerID = 2) z2z
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID
WHERE z2r.IsActiveForNewWork = 1

-- ===== [3] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT spn.SPPhysicalZip,
spn.ServiceProviderID,
z2r.Region,
z2r.Route,
spn.SPPhysicalState as State,
z2r.IsAirport,
z2r.IsMilitary,
'' as DriverNotes,
CityName,
IsActiveForNewWork,
IsActiveForCalendar,
Destination_Zipcode, [Zone]
FROM tagnet_Geo_Zipcode2RouteSPN z2r
CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone WHERE Destination_Zipcode = z2r.Zipcode AND PartnerID = 2) z2z
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID

where spn.serviceproviderID in ('AZ008', 'AZ018', 'CA032', 'CA066', 'CO009', 'CO014', 'IN014', 'KY007', 'KY012', 'ME003', 'MI006', 'NV002', 'OR001', 'OR012', 'OR013', 'OR015', 'UT010', 'WA021', 'WA023', 'WI012', 'WV001')

-- ===== [4] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT  spn.SPPhysicalZip, CityName, spn.SPPhysicalState as State,  spn.ServiceProviderID, CONCAT('FragilePAK_', spn.ServiceProviderID) as FCPCOde, Destination_Zipcode, [Zone] FROM tagnet_Geo_Zipcode2RouteSPN z2r
CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone WHERE Destination_Zipcode = z2r.Zipcode AND PartnerID = 2) z2z
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID
WHERE z2r.IsActiveForNewWork = 1

