-- SQL_OPTIMIZED version of sql/Surya_Orders.sql: same query, but it first copies only this report's orders
-- (and their headers, addresses, references and scan events) into small indexed temp tables,
-- instead of scanning the whole database. Output verified identical to the original.
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

-- ===== OPTIMIZED: copy only the rows this report needs into indexed temp tables =====
-- (main query below is unchanged, it just reads these small tables instead of the full ones)
SET NOCOUNT ON;
DROP TABLE IF EXISTS #opt_Orders_Surya_Orders;
DROP TABLE IF EXISTS #opt_Headers_Surya_Orders;
DROP TABLE IF EXISTS #opt_AddressPoints_Surya_Orders;
DROP TABLE IF EXISTS #opt_AddRefs_Surya_Orders;
DROP TABLE IF EXISTS #opt_MoveEvents_Surya_Orders;
DROP TABLE IF EXISTS #opt_Keys_Surya_Orders;
SELECT DISTINCT Orders.PartnerPrimaryOrderID INTO #opt_Keys_Surya_Orders
FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= '2023-07-01 00:00:00.000'
and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')

--and dateadded < '2022-11-30 00:00:00.000'
--AND orders.PartnerID NOT IN('999','3','9263', '99')
--and orders.PartnerID in ('341', '343', '339', '304', '811')
--AND Orders.PartnerID in ('40', '335', '435', '439')

-- DWR
--AND Orders.PartnerID IN('809')

-- Surya
AND Orders.PartnerID in ('1046','1138')


--AND Orders.PartnerID in ('40', '335', '435', '439')
--AND Orders.PartnerID IN('23', '205')
--AND partners.Partnername in ('%Dania%', '%Scandinavian Designs%')
--AND headers.shippername in ('Rove', 'Four Hands', 'Houston Houston')
--and ld.Address1 like '%5600 Knot%'
--AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274', '553', '335')
--and orders.PartnerID in ('375', '377', '379', '381')
--AND Orders.PartnerID IN('213','208','209','212','210','211', '355')
--and confirmedDL.lastdl is null
--and  Orders.PartnerID IN('735', '737', '739')
--and orders.PartnerID in ('255', '461')

--and orders.ServiceProviderID like '%NC014%'
--AND orders.PartnerID IN ('263')
--and notes.NoteCode = 'HO'
--AND orders.PartnerID IN ('276', '281')
--AND Dateadded > (GETDATE()-180)
--and partnername like '%RST Brands%'
--and pap.city like '%Redlands%'
--and headers.ShipperName like '%MCCREARY MODERN%'
--and orders.DLName like '%Aarons%'
--AND partners.Partnername like '%Vanhunks%'
--and orders.PartnerPrimaryOrderID in ('902774665X', '9027741681'
--and UL.state = 'AZ'



--);
CREATE UNIQUE CLUSTERED INDEX cx ON #opt_Keys_Surya_Orders (PartnerPrimaryOrderID);
SELECT JobRecID, PartnerID, PartnerPrimaryOrderID, OrderState, OrderStatus, JobType, ServiceProviderID, PUActualArrive, DLState, DLZipcode, DLActualArrive, ServiceLevel INTO #opt_Orders_Surya_Orders FROM dbo.tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Surya_Orders);
CREATE CLUSTERED INDEX cx ON #opt_Orders_Surya_Orders (PartnerPrimaryOrderID, JobType);
CREATE INDEX ix_jr ON #opt_Orders_Surya_Orders (JobRecID);
SELECT PartnerID, PartnerPrimaryOrderID, DateAdded, ShipperName, ServiceLevel INTO #opt_Headers_Surya_Orders FROM dbo.tagnet_AppointmentSPN_PartnerOrderHeaders WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Surya_Orders);
CREATE CLUSTERED INDEX cx ON #opt_Headers_Surya_Orders (PartnerPrimaryOrderID);
SELECT PartnerID, PartnerPrimaryOrderID, AddressType, Name, Address1, City, State, Zipcode INTO #opt_AddressPoints_Surya_Orders FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Surya_Orders);
CREATE CLUSTERED INDEX cx ON #opt_AddressPoints_Surya_Orders (PartnerPrimaryOrderID, AddressType);
SELECT PartnerID, PartnerPrimaryOrderID, ReferenceType, Reference INTO #opt_AddRefs_Surya_Orders FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Surya_Orders);
CREATE CLUSTERED INDEX cx ON #opt_AddRefs_Surya_Orders (PartnerPrimaryOrderID, ReferenceType);
SELECT JobRecID, MovementDate, MovementCode, MovementFacilityId INTO #opt_MoveEvents_Surya_Orders FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM #opt_Orders_Surya_Orders);
CREATE CLUSTERED INDEX cx ON #opt_MoveEvents_Surya_Orders (JobRecID, MovementCode);
-- ===== original main query (only the table names changed) =====
Select
Partners.PartnerName,
Headers.ShipperName,

CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
Orders.PartnerPrimaryOrderID,
--pap.City,
--orders.ServiceProviderID,
ld.Zipcode,
--movement.MovementCode as [Last Scan],
--movement.MovementDate [Last Scan Date],
--movement.MovementFacilityId [Location],

ul.zipcode,
UL.state,

/*STUFF((SELECT ', '+ ord2.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
AND ord2.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> '')
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
FOR xml PATH ('')), 1, 1, ''
) ServiceProviders,

STUFF((SELECT ', '+ ord2.OrderStatus
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.OrderStatus
FOR xml PATH ('')), 1, 1, ''
) OrderStatus,*/



Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],

/*(SELECT MIN(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr, dbo.tagnet_appointmentSPN_Orders ord
WHERE dr.ResourceID = jr.ResourceID
AND ord.JobRecID =jr.JobRecID
AND ord.partnerprimaryorderid = orders.partnerprimaryorderid) [Scheduled For],*/

MAX(ConfirmedDL.lastdl) as [Delivered],
CASE WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Return],
CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?],
STUFF((SELECT ', '+ ord2.ServiceLevel
FROM #opt_Orders_Surya_Orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, ''
) ServiceLevel
--notes.NoteCode
--headers.Reference2, 
--orders.DLName,
--orders.OrderStatus,
--CAST(MAX(eta.ArrivalDateB) as date) [ETA]
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CV') > 0 THEN 1 ELSE 0 END [CV]


FROM #opt_Orders_Surya_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN #opt_Headers_Surya_Orders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, PUActualArrive
FROM #opt_Orders_Surya_Orders
WHERE Jobtype = 'vendor_pickup'
AND OrderStatus !='Canceled/Ignore') as VP
ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM #opt_AddRefs_Surya_Orders
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM #opt_Orders_Surya_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, DLZipcode, OrderStatus
FROM #opt_Orders_Surya_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore') as DLstate
ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM #opt_MoveEvents_Surya_Orders a
INNER JOIN #opt_Orders_Surya_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON

onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID, origin.Address1
FROM #opt_AddressPoints_Surya_Orders origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM #opt_AddressPoints_Surya_Orders
WHERE Addresstype = 'UL') as UL
ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM #opt_Orders_Surya_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

/* (unused join removed by optimizer script) */

/* (unused join removed by optimizer script) */ 

/* (unused join removed by optimizer script) */



--outer apply ( select OrderState
--from dbo.tagnet_appointmentSPN_Orders

/*left join(select PartnerPrimaryOrderID, city
from dbo.tagnet_AppointmentSPN_PartnerAddressPoints) as pap
on orders.PartnerPrimaryOrderID=pap.PartnerPrimaryOrderID*/

/*outer apply(select ome.*, o.partnerprimaryorderID
from dbo.tagnet_AppointmentSPN_OrderMovementEvents as ome
join dbo.tagnet_AppointmentSPN_Orders as o
on ome.JobRecID=o.JobRecID
where movEvents.MovementCode in ('Setonboardscan', 'SetTruckload', 'SetTruckunload', 'outfordelivery')
and movEvents.PartnerPrimaryOrderID= orders.PartnerPrimaryOrderID) movement*/



WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= '2023-07-01 00:00:00.000'
and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')

--and dateadded < '2022-11-30 00:00:00.000'
--AND orders.PartnerID NOT IN('999','3','9263', '99')
--and orders.PartnerID in ('341', '343', '339', '304', '811')
--AND Orders.PartnerID in ('40', '335', '435', '439')

-- DWR
--AND Orders.PartnerID IN('809')

-- Surya
AND Orders.PartnerID in ('1046','1138')


--AND Orders.PartnerID in ('40', '335', '435', '439')
--AND Orders.PartnerID IN('23', '205')
--AND partners.Partnername in ('%Dania%', '%Scandinavian Designs%')
--AND headers.shippername in ('Rove', 'Four Hands', 'Houston Houston')
--and ld.Address1 like '%5600 Knot%'
--AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274', '553', '335')
--and orders.PartnerID in ('375', '377', '379', '381')
--AND Orders.PartnerID IN('213','208','209','212','210','211', '355')
--and confirmedDL.lastdl is null
--and  Orders.PartnerID IN('735', '737', '739')
--and orders.PartnerID in ('255', '461')

--and orders.ServiceProviderID like '%NC014%'
--AND orders.PartnerID IN ('263')
--and notes.NoteCode = 'HO'
--AND orders.PartnerID IN ('276', '281')
--AND Dateadded > (GETDATE()-180)
--and partnername like '%RST Brands%'
--and pap.city like '%Redlands%'
--and headers.ShipperName like '%MCCREARY MODERN%'
--and orders.DLName like '%Aarons%'
--AND partners.Partnername like '%Vanhunks%'
--and orders.PartnerPrimaryOrderID in ('902774665X', '9027741681'
--and UL.state = 'AZ'



--)

GROUP BY
Partners.PartnerName,
Headers.ShipperName,
ld.Zipcode,
ul.zipcode,
UL.state,
--pap.city,
--movement.MovementCode,
--movement.MovementDate,
--movement.MovementFacilityId,
Ref.Reference,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
--orders.ServiceProviderID,
onbscan.onb,
--notes.notecode,
ConfirmedDL.lastdl
--headers.Reference2,
--orders.dlName,
--orders.orderstatus

ORDER BY Headers.DateAdded DESC
