-- Custom SQL extracted from Tableau workbook: Volume KPIs
-- Project: default   Workbook ID: 8a773d71-c587-44ce-bbe1-bf3c987c44dc
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: analysis_dailyvolumecounts (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
SELECT CASE WHEN sps.Type IS NULL AND ppr.ServiceProviderID IN('CA099','IN099','PA099','NC014','TX099','UT001', 'UT005','GA099') THEN 'Crossdock' ELSE sps.Type END [Type],
[AddedToTable],
CASE
WHEN LEFT(OrderStatus, 6) = 'Load R' THEN 'Load Required'
WHEN LEFT(OrderStatus, 14) = 'Resources Need' THEN 'Resources Needed'
ELSE OrderStatus
END OrderStatus,
[ShipperName],
[PartnerPrimaryOrderID],
ppr.[ServiceProviderID],
[ConsigneeName],
[LastScan],
[OrderState],
[NumberOfDays],
[JobType]
FROM [tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] ppr

LEFT JOIN (
select CASE WHEN ServiceProviderID IN('CA099','IN099','PA099','NC014','TX099','UT001', 'UT005','GA099') THEN 'Crossdock' ELSE 'Active' END  [Type], serviceProviderID
from [OLD-SQL].[tagnet].dbo.tagnet_Geo_Zipcode2RouteSPN
where IsActiveForNewWork = 1
group by ServiceProviderID
UNION
SELECT 
CASE WHEN RIGHT(asp.ServiceProviderID, 3) IN('200','201','202','203','204','205', '206') then 'AM' else 'ALT' end [Type],
asp.ServiceProviderID
FROM [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_AlternativeServiceProviderByZipcode] asp
GROUP BY asp.ServiceProviderID
) sps
ON sps.ServiceProviderID = ppr.ServiceProviderID

WHERE (SPS.ServiceProviderID IS NOT NULL OR ppr.ServiceProviderID IN('CA099','IN099','PA099','NC014','TX099','UT001', 'UT005','GA099'))
--AND AddedToTable >> '2021-08-10'
	--ORDER BY SPS.Type, temptable.ServiceProviderID, temptable.OrderStatus
	--AND temptable.ServiceProviderID = 'tx099'

	--AND PartnerPrimaryOrderID = '208U41809'

-- ===== [2] Data source: analysis_dailyvolumecounts (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
SELECT CASE WHEN sps.Type IS NULL AND ppr.ServiceProviderID IN('CA099','IN099','PA099','NC014','TX099','UT001', 'UT005','GA099') THEN 'Crossdock' ELSE sps.Type END [Type],
[AddedToTable],
CASE
WHEN LEFT(OrderStatus, 6) = 'Load R' THEN 'Load Required'
WHEN LEFT(OrderStatus, 14) = 'Resources Need' THEN 'Resources Needed'
ELSE OrderStatus
END OrderStatus,
[ShipperName],
[PartnerPrimaryOrderID],
ppr.[ServiceProviderID],
[ConsigneeName],
[LastScan],
[OrderState],
[NumberOfDays],
[JobType]
FROM [tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] ppr

LEFT JOIN (
select CASE WHEN ServiceProviderID IN('CA099','IN099','PA099','NC014','TX099','UT001', 'UT005','GA099') THEN 'Crossdock' ELSE 'Active' END  [Type], serviceProviderID
from [OLD-SQL].[tagnet].dbo.tagnet_Geo_Zipcode2RouteSPN
where IsActiveForNewWork = 1
group by ServiceProviderID
UNION
SELECT 
CASE WHEN RIGHT(asp.ServiceProviderID, 3) IN('200','201','202','203','204','205', '206') then 'AM' else 'ALT' end [Type],
asp.ServiceProviderID
FROM [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_AlternativeServiceProviderByZipcode] asp
GROUP BY asp.ServiceProviderID
) sps
ON sps.ServiceProviderID = ppr.ServiceProviderID

WHERE (SPS.ServiceProviderID IS NOT NULL OR ppr.ServiceProviderID IN('CA099','IN099','PA099','NC014','TX099','UT001', 'UT005','GA099'))
--AND AddedToTable >> '2021-08-10'
	--ORDER BY SPS.Type, temptable.ServiceProviderID, temptable.OrderStatus
	--AND temptable.ServiceProviderID = 'tx099'

	--AND PartnerPrimaryOrderID = '208U41809'

