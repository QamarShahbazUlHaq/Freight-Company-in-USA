-- Custom SQL extracted from Tableau workbook: Resources Report
-- Project: Delivery   Workbook ID: 61a83050-78ef-42a6-a268-ef4f39c3b149
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
--DECLARE @startdate datetime, @enddate datetime
--SELECT @startdate = '2020-10-15', @enddate = '2020-10-17'--, @locationcode = 'ME002';*/
SELECT a.ServiceProviderID,
       a.Route,
     --  resourcesneeded.PartnerPrimaryOrderID,
	   CASE WHEN zone.zone IS NULL THEN 'None' ELSE zone.zone END as zone,
       a.EventDate,
       a.OrderCapacity [Capacity],
	   --substractfromopen.substractfromopen,
	   CASE WHEN TRIM(COALESCE(a.ResourceSpecialInstructions, '')) LIKE '' THEN 0
	        ELSE LEN(TRIM(COALESCE(a.ResourceSpecialInstructions, ''))) - LEN(REPLACE(TRIM(COALESCE(a.ResourceSpecialInstructions, '')), ',', '')) + 1
	   END to_remove,
       ISNULL(d.orders, 0) [Scheduled],
       CASE
           WHEN ISNULL(a.OrderCapacity, 0) - ISNULL(d.orders, 0) << 0 THEN
               0
           ELSE
               ISNULL(a.OrderCapacity, 0) - ISNULL(d.orders, 0)
       END [Open],
       ISNULL(readytoschedule.rtsorders, 0) [Ready to Schedule],
       ISNULL(resourcesneeded.rnorders, 0) [Reasources Needed],
       CASE
           WHEN ISNULL(a.OrderCapacity, 0) - ISNULL(d.orders, 0) << ISNULL(readytoschedule.rtsorders, 0)
                                                                             + ISNULL(resourcesneeded.rnorders, 0) THEN
               'Yes'
           ELSE
               'No'
       END [Attention Needed],
       a.IsMilitary,
       a.IsReturn,
       a.ResourceSpecialInstructions,
       a.ResourceLocked,
       CASE
           WHEN a.ResourceLocked IS NOT NULL THEN
               'T'
           ELSE
               'F'
       END [Resource Locked T/F]
FROM tagnet_AppointmentDispatchSPN_DailyResources a


  left outer JOIN tagnet_AppointmentDispatchSPN_Job2Resource c2r
        ON a.ResourceID = c2r.ResourceID
		left outer join dbo.tagnet_appointmentSPN_Orders ord on ord.jobrecid = c2r.JobRecID
 --   OUTER APPLY (
	--	SELECT COUNT(1) total
	--	FROM STRING_SPLIT(COALESCE(a.ResourceSpecialInstructions, ''), ',') pros
	--		 JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh ON poh.PartnerPrimaryOrderID = pros.value
	--) test_join
    left join
    (
        SELECT b.ResourceID,
               COUNT(c.PartnerPrimaryOrderID) orders
        FROM tagnet_AppointmentDispatchSPN_Job2Resource b
            LEFT JOIN tagnet_AppointmentSPN_Orders c
                ON b.JobRecID = c.JobRecID
        GROUP BY b.ResourceID
	
    ) d
       on d.ResourceID = a.ResourceID
    LEFT JOIN
    (
        SELECT orders.ServiceProviderID,
               ziproutes.Route,
               COUNT(PartnerPrimaryOrderID) rtsorders
        FROM dbo.tagnet_AppointmentSPN_Orders orders
            LEFT JOIN tagnet_Geo_Zipcode2RouteSPN ziproutes
                ON ziproutes.Zipcode = orders.DLZipcode
                   AND ziproutes.ServiceProviderID = orders.ServiceProviderID
        WHERE OrderState IN ( 15 )
              AND JobType = 'Delivery'
        GROUP BY orders.ServiceProviderID,
                 ziproutes.Route
    ) readytoschedule
        ON readytoschedule.Route = a.Route
           AND readytoschedule.ServiceProviderID = a.ServiceProviderID
    LEFT JOIN
    (
        SELECT orders.ServiceProviderID,
               ziproutes.Route,
               COUNT(PartnerPrimaryOrderID) rnorders,
               PartnerPrimaryOrderID
        FROM dbo.tagnet_AppointmentSPN_Orders orders
            LEFT JOIN tagnet_Geo_Zipcode2RouteSPN ziproutes
                ON ziproutes.Zipcode = orders.DLZipcode
                   AND ziproutes.ServiceProviderID = orders.ServiceProviderID
        WHERE OrderState IN ( 36 )
              AND JobType = 'Delivery'
        GROUP BY orders.ServiceProviderID,
                 ziproutes.Route,
                 PartnerPrimaryOrderID
    ) resourcesneeded
        ON resourcesneeded.Route = a.Route
           AND resourcesneeded.ServiceProviderID = a.ServiceProviderID

OUTER apply (select z.[zone]

from tagnet_Geo_Zipcode2Zone_NormalizedZones z
where z.Destination_Zipcode = ord.DLZipcode


) zone
WHERE EventDate >>= <[Parameters].[Parameter 1]>
and EventDate  << DATEADD(DAY,1,<[Parameters].[Parameter 2]>)
      --AND a.ResourceLocked  IS NULL -- ADD TO SELECT AND CREATE TOGGLE IN TABLEAU
     -- AND a.ServiceProviderID = 'CA074'
GROUP BY a.Route,
         a.ServiceProviderID,
         a.EventDate,
		 zone.zone,
		 A.OrderCapacity,
		 d.orders,
         a.ResourceLocked,
         readytoschedule.rtsorders,
         resourcesneeded.rnorders,
         a.IsMilitary,
         resourcesneeded.PartnerPrimaryOrderID,
         a.IsReturn,
         a.ResourceSpecialInstructions
--SELECT * FROM tagnet_AppointmentDispatchSPN_DailyResources a

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
--DECLARE @startdate datetime, @enddate datetime
--SELECT @startdate = '2020-10-15', @enddate = '2020-10-17'--, @locationcode = 'ME002';*/
SELECT a.ServiceProviderID,
       a.Route,
     --  resourcesneeded.PartnerPrimaryOrderID,
	   CASE WHEN zone.zone IS NULL THEN 'None' ELSE zone.zone END as zone,
       a.EventDate,
       a.OrderCapacity [Capacity],
	   --substractfromopen.substractfromopen,
	   CASE WHEN TRIM(COALESCE(a.ResourceSpecialInstructions, '')) LIKE '' THEN 0
	        ELSE LEN(TRIM(COALESCE(a.ResourceSpecialInstructions, ''))) - LEN(REPLACE(TRIM(COALESCE(a.ResourceSpecialInstructions, '')), ',', '')) + 1
	   END to_remove,
       ISNULL(d.orders, 0) [Scheduled],
       CASE
           WHEN ISNULL(a.OrderCapacity, 0) - ISNULL(d.orders, 0) << 0 THEN
               0
           ELSE
               ISNULL(a.OrderCapacity, 0) - ISNULL(d.orders, 0)
       END [Open],
       ISNULL(readytoschedule.rtsorders, 0) [Ready to Schedule],
       ISNULL(resourcesneeded.rnorders, 0) [Reasources Needed],
       CASE
           WHEN ISNULL(a.OrderCapacity, 0) - ISNULL(d.orders, 0) << ISNULL(readytoschedule.rtsorders, 0)
                                                                             + ISNULL(resourcesneeded.rnorders, 0) THEN
               'Yes'
           ELSE
               'No'
       END [Attention Needed],
       a.IsMilitary,
       a.IsReturn,
       a.ResourceSpecialInstructions,
       a.ResourceLocked,
       CASE
           WHEN a.ResourceLocked IS NOT NULL THEN
               'T'
           ELSE
               'F'
       END [Resource Locked T/F]
FROM tagnet_AppointmentDispatchSPN_DailyResources a


  left outer JOIN tagnet_AppointmentDispatchSPN_Job2Resource c2r
        ON a.ResourceID = c2r.ResourceID
		left outer join dbo.tagnet_appointmentSPN_Orders ord on ord.jobrecid = c2r.JobRecID
 --   OUTER APPLY (
	--	SELECT COUNT(1) total
	--	FROM STRING_SPLIT(COALESCE(a.ResourceSpecialInstructions, ''), ',') pros
	--		 JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh ON poh.PartnerPrimaryOrderID = pros.value
	--) test_join
    left join
    (
        SELECT b.ResourceID,
               COUNT(c.PartnerPrimaryOrderID) orders
        FROM tagnet_AppointmentDispatchSPN_Job2Resource b
            LEFT JOIN tagnet_AppointmentSPN_Orders c
                ON b.JobRecID = c.JobRecID
        GROUP BY b.ResourceID
	
    ) d
       on d.ResourceID = a.ResourceID
    LEFT JOIN
    (
        SELECT orders.ServiceProviderID,
               ziproutes.Route,
               COUNT(PartnerPrimaryOrderID) rtsorders
        FROM dbo.tagnet_AppointmentSPN_Orders orders
            LEFT JOIN tagnet_Geo_Zipcode2RouteSPN ziproutes
                ON ziproutes.Zipcode = orders.DLZipcode
                   AND ziproutes.ServiceProviderID = orders.ServiceProviderID
        WHERE OrderState IN ( 15 )
              AND JobType = 'Delivery'
        GROUP BY orders.ServiceProviderID,
                 ziproutes.Route
    ) readytoschedule
        ON readytoschedule.Route = a.Route
           AND readytoschedule.ServiceProviderID = a.ServiceProviderID
    LEFT JOIN
    (
        SELECT orders.ServiceProviderID,
               ziproutes.Route,
               COUNT(PartnerPrimaryOrderID) rnorders,
               PartnerPrimaryOrderID
        FROM dbo.tagnet_AppointmentSPN_Orders orders
            LEFT JOIN tagnet_Geo_Zipcode2RouteSPN ziproutes
                ON ziproutes.Zipcode = orders.DLZipcode
                   AND ziproutes.ServiceProviderID = orders.ServiceProviderID
        WHERE OrderState IN ( 36 )
              AND JobType = 'Delivery'
        GROUP BY orders.ServiceProviderID,
                 ziproutes.Route,
                 PartnerPrimaryOrderID
    ) resourcesneeded
        ON resourcesneeded.Route = a.Route
           AND resourcesneeded.ServiceProviderID = a.ServiceProviderID

OUTER apply (select z.[zone]

from tagnet_Geo_Zipcode2Zone_NormalizedZones z
where z.Destination_Zipcode = ord.DLZipcode


) zone
WHERE EventDate >>= <[Parameters].[Parameter 1]>
and EventDate  << DATEADD(DAY,1,<[Parameters].[Parameter 2]>)
      --AND a.ResourceLocked  IS NULL -- ADD TO SELECT AND CREATE TOGGLE IN TABLEAU
     -- AND a.ServiceProviderID = 'CA074'
GROUP BY a.Route,
         a.ServiceProviderID,
         a.EventDate,
		 zone.zone,
		 A.OrderCapacity,
		 d.orders,
         a.ResourceLocked,
         readytoschedule.rtsorders,
         resourcesneeded.rnorders,
         a.IsMilitary,
         resourcesneeded.PartnerPrimaryOrderID,
         a.IsReturn,
         a.ResourceSpecialInstructions
--SELECT * FROM tagnet_AppointmentDispatchSPN_DailyResources a

