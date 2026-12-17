-- Custom SQL extracted from Tableau workbook: FragilePAK Zip List With Zones and Warehouse Information Revised
-- Project: KPIs   Workbook ID: f25be7d4-0f0b-49a5-84c2-fb1cb48da067
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
spn.SPPhysicalZip
,
CASE
WHEN ISNULL(CityName, '') = '' THEN pap.city
ELSE CityName
END as CityName
--, spn.SPPhysicalState as State2
, spn.ServiceProviderID, CONCAT('FragilePAK_', spn.ServiceProviderID) as FCPCOde
, Destination_Zipcode, isnull(ord.State,pap.State) as State, [Zone]
, z2z.Distance
, line.CrossDock

FROM tagnet_Geo_Zipcode2RouteSPN z2r

INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID

CROSS APPLY (SELECT top 1 *
    FROM tagnet_Geo_Zipcode2Zone
    WHERE Destination_Zipcode = z2r.Zipcode 
	AND Origin_zipcode = spn.SPPhysicalZip 
	AND PartnerID = 2) z2z

outer apply (select state, zipcode
    from dbo.tagnet_Geo_ZipcodeInfo
    where Destination_Zipcode = zipcode) ord

outer apply (select top 1 state, zipcode, city
    from tagnet_AppointmentSPN_PartnerAddressPoints
    where Zipcode = SPPhysicalZip
	Order by PartnerPrimaryOrderID DESC
	) pap


outer apply (SELECT
	    lr.Origin CrossDock,
	    lr.Destination LastMileFacility,
	    lr.Lane,
		z2r.Zipcode
		FROM dbo.tagnet_Linehaul_Routing lr
		JOIN dbo.tagnet_Geo_Zipcode2RouteSPN z2r2 ON lr.Destination = z2r2.ServiceProviderID
													AND z2r2.IsActiveForNewWork = 1
		JOIN dbo.tagnet_AppointmentSPN_ServiceProviders sp ON sp.ServiceProviderID = lr.Origin
		WHERE z2r2.Zipcode = z2z.Destination_Zipcode
		 AND Destination IN (NextDock)
		 AND Origin NOT IN (Destination)
		 AND 1 = ISNULL(sp.IsCrossDock, 0)) Line


WHERE z2r.IsActiveForNewWork = 1
and z2z.Distance >> 0

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
spn.SPPhysicalZip
,
CASE
WHEN ISNULL(CityName, '') = '' THEN pap.city
ELSE CityName
END as CityName
--, spn.SPPhysicalState as State2
, spn.ServiceProviderID, CONCAT('FragilePAK_', spn.ServiceProviderID) as FCPCOde
, Destination_Zipcode, isnull(ord.State,pap.State) as State, [Zone]
, z2z.Distance
, line.CrossDock

FROM tagnet_Geo_Zipcode2RouteSPN z2r

INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID

CROSS APPLY (SELECT top 1 *
    FROM tagnet_Geo_Zipcode2Zone
    WHERE Destination_Zipcode = z2r.Zipcode 
	AND Origin_zipcode = spn.SPPhysicalZip 
	AND PartnerID = 2) z2z

outer apply (select state, zipcode
    from dbo.tagnet_Geo_ZipcodeInfo
    where Destination_Zipcode = zipcode) ord

outer apply (select top 1 state, zipcode, city
    from tagnet_AppointmentSPN_PartnerAddressPoints
    where Zipcode = SPPhysicalZip
	Order by PartnerPrimaryOrderID DESC
	) pap


outer apply (SELECT
	    lr.Origin CrossDock,
	    lr.Destination LastMileFacility,
	    lr.Lane,
		z2r.Zipcode
		FROM dbo.tagnet_Linehaul_Routing lr
		JOIN dbo.tagnet_Geo_Zipcode2RouteSPN z2r2 ON lr.Destination = z2r2.ServiceProviderID
													AND z2r2.IsActiveForNewWork = 1
		JOIN dbo.tagnet_AppointmentSPN_ServiceProviders sp ON sp.ServiceProviderID = lr.Origin
		WHERE z2r2.Zipcode = z2z.Destination_Zipcode
		 AND Destination IN (NextDock)
		 AND Origin NOT IN (Destination)
		 AND 1 = ISNULL(sp.IsCrossDock, 0)) Line


WHERE z2r.IsActiveForNewWork = 1
and z2z.Distance >> 0

