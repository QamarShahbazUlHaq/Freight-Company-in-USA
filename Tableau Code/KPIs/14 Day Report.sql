-- Custom SQL extracted from Tableau workbook: 14 Day Report
-- Project: KPIs   Workbook ID: 9cd192d9-3c2d-4122-973d-0ee6f03f195e
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
select orders.PartnerPrimaryOrderID as [PRO Number], 
partners.PartnerName,

--orders.DLActualArrive, 
poh.DateAdded,

onbscan.onb [First Scan],

ostat.orderstatus [Order Status],

'N' [Invoice?],



--LastDL.orderstatus [Current State], 

(SELECT MAX(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_Orders o
WHERE dr.ResourceID = jr.ResourceID
AND o.JobRecID =jr.JobRecID
and o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
group by o.PartnerPrimaryOrderID
) [Scheduled Delivery Date],


max(orders.ServiceProviderID) as [FC],

poh.ShipperName [Origin Name],

ld.city [Origin City],

ld.state [Origin State],

ld.zipcode [Origin Zip],

--lastdl.dlName as [Dest Name],

ul.city [Dest City],

ul.state [Dest State],

ul.zipcode [Dest Zip],

pfi.QuantityOnboarded as [Pieces],

pfi.Weight Weight,

datediff(d, max(poh.DateAdded), getdate()) as [Number of Days]
--onbscan.rn

--row_number() over (partition by orders.partnerprimaryorderID order by onbscan.onb)  as rn

from 
tagnet_AppointmentSPN_PartnerOrderHeaders poh 

INNER JOIN dbo.tagnet_AppointmentSPN_Orders as orders on poh.PartnerID = orders.PartnerID
and poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners partners on partners.PartnerID = orders.partnerID



outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
WHERE poh.PartnerID = LD.PartnerID
and poh.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
AND
Addresstype = 'LD') LD

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
WHERE poh.PartnerID = UL.PartnerID
and poh.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
AND  Addresstype = 'UL'
) UL

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft,
PartnerID
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid, PartnerID
) pfi on poh.PartnerID = pfi.PartnerID AND
poh.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID


OUTER APPLY (SELECT a.PartnerPrimaryOrderID, MIN(a.MovementDate) onb
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents_Reporting a
WHERE 
poh.PartnerID = a.PartnerID
AND poh.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID AND
a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY a.PartnerPrimaryOrderID) onbscan 

--outer apply(select case when z.orderstatus in ('Disposition Needed' 

/*LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID*/

outer apply (select top 1 orderstatus
from dbo.tagnet_AppointmentSPN_Orders z
where poh.PartnerID = z.PartnerID
and poh.partnerprimaryorderid = z.partnerprimaryorderid
AND  z.jobtype = 'Delivery'
and z.OrderState not in (10,
116,
117,
68,
69,
115,
16,
70,
26,
7,
51,
101,
67,
82,
39,
37,
58,
38,
61,
87,
66,
79,
53,
107,
54,
32,
15,
86,
6,
50,
73,
88)


order by z.lastupdate desc) ostat

--where poh.partnerID = @ParID
--where orders.PartnerPrimaryOrderID = '902430013X'
--and ostat.orderstatus is not null
where orders.OrderState not in (106,
10,
116,
117,
68,
69,
115,
16,
70,
26,
7,
51,
101,
67,
82,
39,
37,
58,
38,
61,
87,
66,
79,
53,
107,
54,
32,
15,
86,
6,
50,
73,
88
)

and orders.JobType in ('Delivery')
and orders.OrderState NOT IN('82','10','50')
and cast(onbscan.onb as date) <<= dateadd(d, -14, cast(getdate() as date))
--and ConfirmedDL.lastdl is null
and orders.DLActualArrive is null

AND (orders.ServiceProviderID not IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''

) )

and ( orders.BillingStatusCode != 'I' or orders.BillingStatusCode is null)
--and orders.BillingStatusCode is not null
--or orders.serviceproviderID = 'MO013')
--and orders.BillingStatusCode is null
--and orders.PartnerPrimaryOrderID = '185u215963'


--and orders.ServiceProviderID = 'MO013'

--and onbscan.rn = 1

--and orders.ServiceProviderID not in ('%500', '%200')

group by
orders.partnerprimaryorderID, 
--orders.orderstatus, 
--orders.JobRecID,
partners.partnername,
ld.city,
ld.state,
ld.zipcode,
--lastdl.dlName,
ul.city,
ul.state,
ul.zipcode,
pfi.QuantityOnboarded,
pfi.Weight,
poh.ShipperName,
poh.dateadded,
onbscan.onb,
--orders.BillingStatusCode,
--ConfirmedDL.lastdl,
orders.ServiceProviderID,
ostat.orderstatus
--lastdl.OrderStatus




Union All

select orders.PartnerPrimaryOrderID as [PRO Number], 
partners.PartnerName,

--orders.DLActualArrive, 
poh.DateAdded,

onbscan.onb [First Scan],

ostat.orderstatus [Order Status],

case when orders.BillingStatusCode = 'I' then 'Y' Else 'N' End [Invoice?],


--LastDL.orderstatus [Current State], 

(SELECT MAX(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_Orders o
WHERE dr.ResourceID = jr.ResourceID
AND o.JobRecID =jr.JobRecID
and o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
group by o.PartnerPrimaryOrderID
) [Scheduled Delivery Date],


max(orders.ServiceProviderID) as [FC],

poh.ShipperName [Origin Name],

ld.city [Origin City],

ld.state [Origin State],

ld.zipcode [Origin Zip],

--lastdl.dlName as [Dest Name],

ul.city [Dest City],

ul.state [Dest State],

ul.zipcode [Dest Zip],

pfi.QuantityOnboarded as [Pieces],

pfi.Weight Weight,

datediff(d, max(poh.DateAdded), getdate()) as [Number of Days]
--onbscan.rn

--row_number() over (partition by orders.partnerprimaryorderID order by onbscan.onb)  as rn

from tagnet_AppointmentSPN_PartnerOrderHeaders poh


INNER JOIN dbo.tagnet_AppointmentSPN_Orders as orders on poh.PartnerID = orders.PartnerID
and poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners partners on partners.PartnerID = orders.partnerID




outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
WHERE poh.PartnerID = LD.PartnerID
and poh.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

AND Addresstype = 'LD') LD

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
WHERE poh.PartnerID = UL.PartnerID
and poh.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
AND Addresstype = 'UL') UL

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft,
PartnerID
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid, PartnerID
) pfi on 
poh.PartnerID = pfi.PartnerID AND
poh.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID


OUTER APPLY (SELECT a.PartnerPrimaryOrderID, MIN(a.MovementDate) onb
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents_Reporting a
WHERE 
poh.PartnerID = a.PartnerID
AND poh.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID AND
a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY a.PartnerPrimaryOrderID) onbscan 

--outer apply(select case when z.orderstatus in ('Disposition Needed' 

/*LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID*/

outer apply (select top 1 orderstatus
from dbo.tagnet_AppointmentSPN_Orders z
where poh.PartneriD = z.PartnerID
and poh.partnerprimaryorderid = z.partnerprimaryorderid
 AND z.jobtype = 'Delivery'
and z.OrderState in (51,
101,
67,
58,
61,
87,
53,
107,
32,
15,
86,
6,
88)


order by z.lastupdate desc) ostat

--where poh.partnerID = @ParID
--where orders.PartnerPrimaryOrderID = '902430013X'
--and ostat.orderstatus is not null
where orders.OrderState in (
51,
101,
67,
58,
61,
87,
53,
107,
32,
15,
86,
6,
88
)

--and orders.JobType in ('Delivery')
and orders.OrderState NOT IN('82','10','50')
and cast(onbscan.onb as date) <<= dateadd(d, -14, cast(getdate() as date))
--and ConfirmedDL.lastdl is null
and orders.DLActualArrive is null

AND (orders.ServiceProviderID not IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''

) )

--and ( orders.BillingStatusCode != 'I' or orders.BillingStatusCode is null)
--and orders.BillingStatusCode is not null
--or orders.serviceproviderID = 'MO013')
--and orders.BillingStatusCode is null
--and orders.PartnerPrimaryOrderID = '185u215963'


--and orders.ServiceProviderID = 'MO013'

--and onbscan.rn = 1

--and orders.ServiceProviderID not in ('%500', '%200')

group by
orders.partnerprimaryorderID, 
--orders.orderstatus, 
--orders.JobRecID,
partners.partnername,
ld.city,
ld.state,
ld.zipcode,
--lastdl.dlName,
ul.city,
ul.state,
ul.zipcode,
pfi.QuantityOnboarded,
pfi.Weight,
poh.ShipperName,
poh.dateadded,
onbscan.onb,
orders.BillingStatusCode,
--ConfirmedDL.lastdl,
orders.ServiceProviderID,
ostat.orderstatus
--lastdl.OrderStatus

