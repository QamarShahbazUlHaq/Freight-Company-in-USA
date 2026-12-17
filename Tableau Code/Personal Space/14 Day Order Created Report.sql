-- Custom SQL extracted from Tableau workbook: 14 Day Order Created Report
-- Project: Personal Space   Workbook ID: 0a44e9fd-f4ec-4a20-b1c0-ed3c03227ef6
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
select orders.PartnerPrimaryOrderID as [PRO Number],
orders.partnerid, 
partners.PartnerName,

--orders.DLActualArrive, 
poh2.DateAdded,

onbscan.MovementDate [First Scan],

ome.[MovementDate] [Last Scan],

ome.[MovementFacilityId] [Last Scan Location],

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


max(orders.ServiceProviderID) as [Destination FC],

poh2.ShipperName [Origin Name],


ld.zipcode [Origin Zip],

--lastdl.dlName as [Dest Name],


ul.zipcode [Dest Zip],

pfi.QuantityOnboarded as [Pieces],

pfi.Weight Weight,

code.NoteCode,

datediff(d, max(ome.MovementDate), getdate()) as [Number of Days]
--onbscan.rn

--row_number() over (partition by orders.partnerprimaryorderID order by onbscan.onb)  as rn

from dbo.tagnet_AppointmentSPN_Orders as orders

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners partners on partners.PartnerID = orders.partnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh2 on poh2.PartnerprimaryorderID = orders.PartnerPrimaryOrderID


outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
WHERE Addresstype = 'LD'
and orders.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID) LD

outer apply (Select top 1 nc.notecode
from dbo.tagnet_AppointmentSPN_OrderNotes nc
where nc.notecode = 'CF'
and nc.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
) code

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
WHERE Addresstype = 'UL'
and orders.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID) UL

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID


outer apply(
    SELECT top 1 ome.*
        FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
       where  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
       -- AND ome.MovementDate >> @Cutoff
       AND ome.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED', 'Inventory')
       and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

       order by 
       ome.MovementDate asc

)onbscan

outer apply(
    SELECT top 1 ome.*
        FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
       where  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
       -- AND ome.MovementDate >> @Cutoff
       AND ome.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED', 'Inventory')
       and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

       order by 
       ome.MovementDate desc

)ome
      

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
where z.jobtype = 'Delivery'
and z.partnerprimaryorderid = orders.partnerprimaryorderid
and z.OrderStatus not in (
'Current State',
'Original Returned',
'Completed (NO POD)',
'Claim Allocated to Provider',
'Claim Denied',
'Claim Rec’d',
'Disposal Resolved',
'Claims',
'Claims Resolved',
'Canceled/Ignore',
'Claim Property Damage',
'Ignore Child',
'To Be Disposed',
'Canceled Delivery',
'Pending Claims',
--'PODS Needed',
--'Delivered and Approved',
'Claim Property Damage Resolved',
'Stop Automation / Ignore',
--'Confirmed Returned',
'LINEHAUL_CONFIRMED',
'LINEHAUL_RETURN',
'LINEHAUL_READY',
'LINEHAUL_TENDERED',
'Confirmed Destroyed',
'Dock search', 
--'Escalated Delivery Issues',
'First contact', 
'LINEHAUL_RETURN', 
'No call needed',
'Photos needed', 
'Pickup / Delivery Attempts', 
'PODS Needed',
'Rating Issues',
'Ready to Schedule',
'Split Shipment',
'Unload Required',
'Onboard Required',
'Photos Needed',
'Returns Needing Onboard',
'Delivery Date Scheduled',
'Hold Freight',
'Disposition Needed',
'Delivery Problems',
'Additional Labor Needed',
'Ready For Delivery',
'Delivered and Approved',
'Resources Needed',
'Overage & Shortage',
'Split Shipment Resolved',
'TWE returns',
'Phone # Issues',
'Alternate Providers',
'Capecod Issues',
'Workflow Issues',
'Confirmed Returned',
'Damaged Freight',
'Rate Approval',
'Will Call',
'To Be Returned - DO NOT USE',
'None Selected',
'Quote Needed',
'Window Confirmation Call',
'Crossdock Mis-sort',
'Delivery Problem',
'Attempt',
'Phone # Problem',
'Photos Needed - Packaged Return',
'Confirming On Dock / ASN Order',
'YRC with Return Pro',
'YRC Resolved',
'YRC Disposition Needed',
'YRC Phone Issues',
'YRC Returns',
'Reschedule',
'Ghost Order',
'Quality Check',
'NULL'
)


order by z.lastupdate desc) ostat

--where poh2.partnerID = @ParID
--where orders.PartnerPrimaryOrderID = '902430013X'
--and ostat.orderstatus is not null
where orders.OrderStatus not in (
'Current State',
'Original Returned',
'Completed (NO POD)',
'Claim Allocated to Provider',
'Claim Denied',
'Claim Rec’d',
'Disposal Resolved',
'Claims',
'Claims Resolved',
'Canceled/Ignore',
'Claim Property Damage',
'Ignore Child',
'To Be Disposed',
'Canceled Delivery',
'Pending Claims',
--'PODS Needed',
--'Delivered and Approved',
'Claim Property Damage Resolved',
'Stop Automation / Ignore',
--'Confirmed Returned',
'LINEHAUL_CONFIRMED',
'LINEHAUL_RETURN',
'LINEHAUL_READY',
'LINEHAUL_TENDERED',
'AAFES Returns',
'Confirmed Destroyed',
'Dock search', 
--'Escalated Delivery Issues',
'First contact', 
'LINEHAUL_RETURN', 
'No call needed',
'Photos needed', 
'Pickup / Delivery Attempts', 
'PODS Needed',
'Rating Issues',
'Ready to Schedule',
'Split Shipment',
'Unload Required',
'Onboard Required',
'Photos Needed',
'Returns Needing Onboard',
'Delivery Date Scheduled',
'Hold Freight',
'Disposition Needed',
'Delivery Problems',
'Additional Labor Needed',
'Ready For Delivery',
'Delivered and Approved',
'Resources Needed',
'Overage & Shortage',
'Split Shipment Resolved',
'TWE returns',
'Phone # Issues',
'Alternate Providers',
'Capecod Issues',
'Workflow Issues',
'Confirmed Returned',
'Damaged Freight',
'Rate Approval',
'Will Call',
'To Be Returned - DO NOT USE',
'None Selected',
'Quote Needed',
'Window Confirmation Call',
'Crossdock Mis-sort',
'Delivery Problem',
'Attempt',
'Phone # Problem',
'Photos Needed - Packaged Return',
'Confirming On Dock / ASN Order',
'YRC with Return Pro',
'YRC Resolved',
'YRC Disposition Needed',
'YRC Phone Issues',
'YRC Returns',
'Reschedule',
'Ghost Order',
'Quality Check',
'NULL'

)

and orders.JobType in ('Delivery')
and orders.PartnerID not in ('999')
--and orders.OrderState NOT IN('82','10','50')
and cast(ome.MovementDate as date) <<= dateadd(d, -14, cast(getdate() as date))
--and ConfirmedDL.lastdl is null
and orders.DLActualArrive is null

AND (orders.ServiceProviderID not IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''

) )

and ( orders.BillingStatusCode != 'I' or orders.BillingStatusCode is null)

and orders.ServiceProviderID not in ('TXLIQ',
'TX043',
'ABYTX',
'NH005',
'NJ015',
'NJ008',
'DDDC',
'PALIQ','ABYPA',
'ABYIN',
'INLIQ',
'IL012',
'MO013',
'OH019',
'GALIQ',
'ABYCA',
'CA054',
'CALIQ',
'ARHAUS',
'ARHUS',
'ENLAB'

)

and orders.PartnerID != '437'

and orders.PartnerPrimaryOrderID not in (SELECT
pfi.partnerprimaryorderID
from dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
where [Description] = 'Pending file'
and PartnerID in ('304', '453')) 
--and orders.PartnerPrimaryOrderID = '213U63609'
--and orders.BillingStatusCode is not null
--or orders.serviceproviderID = 'MO013')
--and orders.BillingStatusCode is null
--and orders.PartnerPrimaryOrderID = '185u215963'


--and orders.ServiceProviderID = 'MO013'

--and onbscan.rn = 1

--and orders.ServiceProviderID not in ('%500', '%200')

group by
orders.partnerprimaryorderID, 
orders.partnerid,
--orders.orderstatus, 
--orders.JobRecID,
partners.partnername,
code.NoteCode,
ld.city,
ld.state,
ld.zipcode,
--lastdl.dlName,
ul.city,
ul.state,
ul.zipcode,
pfi.QuantityOnboarded,
pfi.Weight,
poh2.ShipperName,
poh2.dateadded,
ome.MovementFacilityId,
onbscan.MovementDate,
ome.MovementDate,
--orders.BillingStatusCode,
--ConfirmedDL.lastdl,
orders.ServiceProviderID,
ostat.orderstatus
--lastdl.OrderStatus




Union All

select orders.PartnerPrimaryOrderID as [PRO Number],
orders.partnerid, 
partners.PartnerName,

--orders.DLActualArrive, 
poh2.DateAdded,

onbscan.MovementDate [First Scan],
ome.[MovementDate] [Last Scan],
ome.[MovementFacilityId] [Last Scan Location],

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


max(orders.ServiceProviderID) as [Destination FC],

poh2.ShipperName [Origin Name],


ld.zipcode [Origin Zip],

--lastdl.dlName as [Dest Name],


ul.zipcode [Dest Zip],

pfi.QuantityOnboarded as [Pieces],

pfi.Weight Weight,

code.notecode,

datediff(d, max(ome.MovementDate), getdate()) as [Number of Days]
--onbscan.rn

--row_number() over (partition by orders.partnerprimaryorderID order by onbscan.onb)  as rn

from dbo.tagnet_AppointmentSPN_Orders as orders

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners partners on partners.PartnerID = orders.partnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh2 on poh2.PartnerprimaryorderID = orders.PartnerPrimaryOrderID


outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
WHERE Addresstype = 'LD'
and orders.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID) LD

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
WHERE Addresstype = 'UL'
and orders.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID) UL

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

outer apply (Select top 1 nc.notecode
from dbo.tagnet_AppointmentSPN_OrderNotes nc
where nc.notecode = 'CF'
and nc.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
) code


outer apply(
    SELECT top 1 ome.*
        FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
       where  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
       -- AND ome.MovementDate >> @Cutoff
       AND ome.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED', 'Inventory')
       and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

       order by 
       ome.MovementDate asc

)onbscan

outer apply(
    SELECT top 1 ome.*
        FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
       where  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
       -- AND ome.MovementDate >> @Cutoff
       AND ome.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED', 'Inventory')
       and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

       order by 
       ome.MovementDate desc

)ome
      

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
where z.jobtype = 'Delivery'
and z.partnerprimaryorderid = orders.partnerprimaryorderid
and z.OrderStatus in (
'Order Created')


order by z.lastupdate desc) ostat

--where poh2.partnerID = @ParID
--where orders.PartnerPrimaryOrderID = '902430013X'
--and ostat.orderstatus is not null
where orders.OrderStatus in (
'Order Created'
)

--and orders.JobType in ('Delivery')
--and orders.OrderState NOT IN('82','10','50')
and orders.PartnerID not in ('999')
and cast(ome.MovementDate as date) <<= dateadd(d, -14, cast(getdate() as date))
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

and ostat.orderstatus != null

and orders.ServiceProviderID not in ('TXLIQ',
'TX043',
'ABYTX',
'NH005',
'NJ015',
'NJ008',
'DDDC',
'PALIQ','ABYPA',
'ABYIN',
'INLIQ',
'IL012',
'MO013',
'OH019',
'GALIQ',
'ABYCA',
'CA054',
'CALIQ',
'ARHAUS',
'ARHUS',
'ENLAB'

)

--and orders.PartnerPrimaryOrderID = '213U63609'
and orders.PartnerID != '437'

and orders.PartnerPrimaryOrderID not in (SELECT
pfi.partnerprimaryorderID
from dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
where [Description] = 'Pending file'
and PartnerID in ('304', '453')) 


--and orders.ServiceProviderID = 'MO013'

--and onbscan.rn = 1

--and orders.ServiceProviderID not in ('%500', '%200')

group by
orders.partnerprimaryorderID, 
orders.partnerid,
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
poh2.ShipperName,
poh2.dateadded,
onbscan.MovementDate,
ome.MovementDate,
orders.BillingStatusCode,
ome.MovementFacilityId,
--ConfirmedDL.lastdl,
orders.ServiceProviderID,
ostat.orderstatus,
code.notecode
--lastdl.OrderStatus

