SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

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
CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?]
/*STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, ''
) ServiceLevel*/
--notes.NoteCode
--headers.Reference2, 
--orders.DLName,
--orders.OrderStatus,
--CAST(MAX(eta.ArrivalDateB) as date) [ETA]
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CV') > 0 THEN 1 ELSE 0 END [CV]


FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'vendor_pickup'
AND OrderStatus !='Canceled/Ignore') as VP
ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, DLZipcode, OrderStatus
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore') as DLstate
ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID, origin.Address1
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

/*
LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(createdat) ETAcreated
FROM dbo.tagnet_AppointmentSPN_ETA
GROUP by PartnerPrimaryOrderID) etac ON etac.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN  dbo.tagnet_AppointmentSPN_ETA as eta
ON eta.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
AND eta.CreatedAt = etac.ETAcreated 

left join dbo.tagnet_AppointmentSPN_OrderNotes as notes
on notes.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
*/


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
AND Dateadded >= '2024-01-01 00:00:00.000'
--and dateadded < '2022-11-30 00:00:00.000'


-- No Final Mile

/* and orders.PartnerID not in (91017,91016,91009,91008,91007,91006,9938,9937,9930,9929,
							 9923,9922,9919,9918,9917,9916,9898,9897,9886,9885,9880,
							 9879,9860,9859,9756,9754,9753,9750,9749,9678,9668,9667,
							 9664,9663,9304,9303,1017,1016,1009,1008,1007,1006,938,
							 937,930,929,923,922,919,918,917,916,898,897,886,885,
							 880,879,860,859,853,754,753,750,749,687,668,667,664,
							 663,353,303,733,734,735,736,737,738,739,740) */

--BTX
--and orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)

-- Eshipping
--and orders.PartnerID in (1008, 1072)

--WWE-Sair
--and orders.PartnerID in (1128,1130)

--Ghent
--and orders.PartnerID in (1140,1142)

-- DM
--and orders.PartnerID  in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)


and orders.partnerID in (1092)
--AND orders.PartnerID NOT IN('999','3','9263', '99')
--and orders.PartnerID in ('341', '343', '339', '304', '811')
--AND Orders.PartnerID in ('40', '335', '435', '439','1058','1059','1060','1061','1062','1063')
--AND Orders.PartnerID IN('809')
--AND Orders.PartnerID in ('813')
--AND Orders.PartnerID IN('721', '723')
--AND partners.Partnername in ('%Dania%', '%Scandinavian Designs%')
--AND headers.shippername in ('Rove', 'Four Hands', 'Houston Houston')
--and ld.Address1 like '%5600 Knot%'
--AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274', '553', '335')
--and orders.PartnerID in ('375', '377', '379', '381')
--and confirmedDL.lastdl is null
--and orders.PartnerID IN('735', '737', '739')
--and orders.PartnerID in ('607', '609')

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
--and ld.state = 'IN'
--and orders.PartnerID  in (74,415)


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
