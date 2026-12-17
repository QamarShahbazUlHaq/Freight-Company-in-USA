-- Custom SQL extracted from Tableau workbook: Tempur Sealy Return New
-- Project: KPIs   Workbook ID: 9ad6ca62-3246-42b4-8da3-d67ec46011a1
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
Select
Orders.PartnerPrimaryOrderID,
Headers.Reference1,
headers.reference2,
paor.reference,
sl.ServiceLevel,
fcp.fcp,
pfi.Quantity [Pieces],
pfi.weight,
pfi.description,

Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],


MAX(ConfirmedDL.lastdl) as [Delivered]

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


LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus not IN ('Completed (NO POD)', 'Confirmed Returned', 'Delivered and Approved')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID


LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID


LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
sum(Quantity) Quantity,
[description],
[weight]
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid, [description], [weight]
) pfi on
pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID


LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

OUTER APPLY( SELECT TOP 1 sp.ServiceProviderID fcp
	FROM dbo.tagnet_appointmentSPN_Orders sp
	WHERE sp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	AND sp.PartnerID = orders.PartnerID
	AND sp.JobType IN ('PICKUP', 'LINEHAUL')
	--and sp.ServiceLevel = 'return'
	and sp.ServiceProviderID != 'TPLCE'
	AND sp.ServiceProviderID NOT IN (
		(SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
		WHERE ISNULL(MasterSPCode, '' ) <<>> ''))
	ORDER BY sp.CreatedDate DESC
	) fcp

outer apply (select ord.servicelevel
from dbo.tagnet_appointmentSPN_Orders ord
where ord.partnerprimaryorderid = orders.partnerprimaryorderid

--and ord.ServiceLevel = 'Return'
and ord.OrderStatus  not IN ('Completed (NO POD)', 'Confirmed Returned', 'Delivered and Approved')
and ord.ServiceLevel != 'VENDOR_PICKUP'
and ord.JobType = 'Delivery'

) sl

join dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences paor ON paor.PartnerPrimaryOrderID = orders.partnerprimaryorderID and paor.PartnerID = orders.PartnerID
and referencetype = 'CR' 



--Pickup, linehaul return

WHERE OrderState NOT IN (10,50,82)
 and Dateadded >>=  '2021-08-01 00:00:00.000'
--and dateadded << '2021-06-09 00:00:00.000'
AND Orders.PartnerID IN('737', '735', '739')
and ConfirmedDL.lastdl is null
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

and orders.OrderStatus  not IN ('Completed (NO POD)', 'Confirmed Returned', 'Delivered and Approved')
and sl.ServiceLevel not in ('VENDOR_PICKUP')
and orders.JobType = 'Delivery'
and onbscan.onb is not null
and sl.ServiceLevel is not null
and fcp.fcp is not null
and fcp.fcp != '0'

/*and fcp.fcp in (SELECT ServiceProviderID FROM tagnet_AppointmentSPN_Orders
    WHERE serviceproviderid = 'TP001'

)*/

--and 
--and paor.ReferenceType = 'CR'
--and sl.ServiceLevel = 'Return'

--RA, RT, R
--reference to their HuB, BUMT = MT057

--partnerorderheaders
--and orders.PartnerPrimaryOrderID = '735U1560945'

GROUP BY
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
paor.reference,
onbscan.onb,
ConfirmedDL.lastdl,
pfi.Quantity,
headers.Reference1,
headers.Reference2,
pfi.weight,
pfi.description,
fcp.fcp,
sl.ServiceLevel

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
Select
Orders.PartnerPrimaryOrderID,
Headers.Reference1,
headers.reference2,
paor.reference,
sl.ServiceLevel,
fcp.fcp,
pfi.Quantity [Pieces],
pfi.weight,
pfi.description,

Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],


MAX(ConfirmedDL.lastdl) as [Delivered]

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


LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus not IN ('Completed (NO POD)', 'Confirmed Returned', 'Delivered and Approved')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID


LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID


LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
sum(Quantity) Quantity,
[description],
[weight]
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid, [description], [weight]
) pfi on
pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID


LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

OUTER APPLY( SELECT TOP 1 sp.ServiceProviderID fcp
	FROM dbo.tagnet_appointmentSPN_Orders sp
	WHERE sp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	AND sp.PartnerID = orders.PartnerID
	AND sp.JobType IN ('PICKUP', 'LINEHAUL')
	--and sp.ServiceLevel = 'return'
	and sp.ServiceProviderID != 'TPLCE'
	AND sp.ServiceProviderID NOT IN (
		(SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
		WHERE ISNULL(MasterSPCode, '' ) <<>> ''))
	ORDER BY sp.CreatedDate DESC
	) fcp

outer apply (select ord.servicelevel
from dbo.tagnet_appointmentSPN_Orders ord
where ord.partnerprimaryorderid = orders.partnerprimaryorderid

--and ord.ServiceLevel = 'Return'
and ord.OrderStatus  not IN ('Completed (NO POD)', 'Confirmed Returned', 'Delivered and Approved')
and ord.ServiceLevel != 'VENDOR_PICKUP'
and ord.JobType = 'Delivery'

) sl

join dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences paor ON paor.PartnerPrimaryOrderID = orders.partnerprimaryorderID and paor.PartnerID = orders.PartnerID
and referencetype = 'CR' 



--Pickup, linehaul return

WHERE OrderState NOT IN (10,50,82)
 and Dateadded >>=  '2021-08-01 00:00:00.000'
--and dateadded << '2021-06-09 00:00:00.000'
AND Orders.PartnerID IN('737', '735', '739')
and ConfirmedDL.lastdl is null
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

and orders.OrderStatus  not IN ('Completed (NO POD)', 'Confirmed Returned', 'Delivered and Approved')
and sl.ServiceLevel not in ('VENDOR_PICKUP')
and orders.JobType = 'Delivery'
and onbscan.onb is not null
and sl.ServiceLevel is not null
and fcp.fcp is not null
and fcp.fcp != '0'

/*and fcp.fcp in (SELECT ServiceProviderID FROM tagnet_AppointmentSPN_Orders
    WHERE serviceproviderid = 'TP001'

)*/

--and 
--and paor.ReferenceType = 'CR'
--and sl.ServiceLevel = 'Return'

--RA, RT, R
--reference to their HuB, BUMT = MT057

--partnerorderheaders
--and orders.PartnerPrimaryOrderID = '735U1560945'

GROUP BY
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
paor.reference,
onbscan.onb,
ConfirmedDL.lastdl,
pfi.Quantity,
headers.Reference1,
headers.Reference2,
pfi.weight,
pfi.description,
fcp.fcp,
sl.ServiceLevel

