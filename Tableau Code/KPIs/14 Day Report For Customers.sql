-- Custom SQL extracted from Tableau workbook: 14 Day Report For Customers
-- Project: KPIs   Workbook ID: 87343e09-6cef-4b19-ba4c-09a8c3000a15
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
select orders.PartnerPrimaryOrderID as [PRO Number], 
orders.partnerID,
partners.PartnerName,

--orders.DLActualArrive,
poh2.Reference1,
poh2.Reference2, 
poh2.DateAdded,

onbscan.onb [First Scan],
lastscan.ls [Last Scan Type],

ostat.orderstatus [Order Status],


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

poh2.ShipperName [Origin Name],

ld.city [Origin City],

ld.state [Origin State],

ld.zipcode [Origin Zip],

--lastdl.dlName as [Dest Name],

ul.city [Dest City],

ul.state [Dest State],

ul.zipcode [Dest Zip],

pfi.QuantityOnboarded as [Pieces],

pfi.Weight Weight,

--datediff(d, max(poh2.DateAdded), getdate()) as [Number of Days]
--onbscan.rn

( DATEDIFF(DAY, onbscan.onb, getdate())
				- DATEDIFF(WEEK, onbscan.onb, getdate()) * 2
				- CASE 
					WHEN DATEPART(WEEKDAY, onbscan.onb) in (1, 7) THEN 1 ELSE 0 END
				- CASE 
					WHEN DATEPART(WEEKDAY, getdate()) in (1, 7) THEN 1 ELSE 0 END
			)as [Number of Days]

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


LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

outer apply (select top 1 (a.movementcode) ls
from dbo.tagnet_AppointmentSPN_OrderMovementEvents a
inner join dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
where orders.PartnerPrimaryOrderID = b.PartnerPrimaryOrderID

and a.MovementFacilityId not in ('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
AND a.movementdate = (SELECT top 1 (ome2.movementdate)
                FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome2
                JOIN dbo.tagnet_appointmentSPN_Orders ord2 ON ome2.JobRecID = ord2.JobRecID
                WHERE ord2.PartnerPrimaryOrderID = orders.partnerprimaryorderid
                AND ome2.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED')
            order by ome2.movementdate desc
             --   and ome2.MovementCode is not null

--and a.MovementCode in ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED')


)

--order by a.MovementDate desc
) lastscan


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
'Delivered and Approved',
'Claim Property Damage Resolved',
'Stop Automation / Ignore',
--'Confirmed Returned',
'LINEHAUL_CONFIRMED',
--'LINEHAUL_RETURN',
'LINEHAUL_READY',
'LINEHAUL_TENDERED',
'Confirmed Destroyed')


order by z.lastupdate desc) ostat

--where poh2.partnerID = '2'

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
'Delivered and Approved',
'Claim Property Damage Resolved',
'Stop Automation / Ignore',
--'Confirmed Returned',
'LINEHAUL_CONFIRMED',
--'LINEHAUL_RETURN',
'LINEHAUL_READY',
'LINEHAUL_TENDERED',
'Confirmed Destroyed')

and orders.JobType in ('Delivery', 'Return')
and orders.OrderState NOT IN('82','10','50')
and cast(onbscan.onb as date) <<= dateadd(d, -14, cast(getdate() as date))
--and ConfirmedDL.lastdl is null
and orders.DLActualArrive is null
--and orders.PartnerPrimaryOrderID = '263U264782'

AND (orders.ServiceProviderID not IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
) )--or orders.serviceproviderID = 'MO013')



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
poh2.ShipperName,
poh2.dateadded,
onbscan.onb,
lastscan.ls,
poh2.reference1,
poh2.reference2,
--ConfirmedDL.lastdl,
orders.ServiceProviderID,
orders.partnerid,
ostat.orderstatus
--lastdl.OrderStatus

