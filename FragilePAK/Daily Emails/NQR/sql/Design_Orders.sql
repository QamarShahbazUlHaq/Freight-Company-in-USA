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
CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?],
STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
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

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(createdat) ETAcreated
FROM dbo.tagnet_AppointmentSPN_ETA
GROUP by PartnerPrimaryOrderID) etac ON etac.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN  dbo.tagnet_AppointmentSPN_ETA as eta
ON eta.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
AND eta.CreatedAt = etac.ETAcreated 

left join dbo.tagnet_AppointmentSPN_OrderNotes as notes
on notes.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

 


WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= DATEADD(DAY, -365, GETDATE())
and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')
 
AND Orders.PartnerID IN(809,810)
 

GROUP BY
Partners.PartnerName,
Headers.ShipperName,
ld.Zipcode,
ul.zipcode,
UL.state,
 
Ref.Reference,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
 onbscan.onb,
 ConfirmedDL.lastdl
 

ORDER BY Headers.DateAdded DESC
