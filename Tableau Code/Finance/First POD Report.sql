-- Custom SQL extracted from Tableau workbook: First POD Report
-- Project: Finance   Workbook ID: 980d75a3-fb17-4cad-932b-378990f505fa
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
--isnull(masp.MasterPartnerName, par.PartnerName) as [MasterPartnerName],
par.PartnerName as [Partnername],
par.PartnerID,
--orders.PartnerPrimaryOrderID [ProNumber],
--isnull(cast(sysad.AD as date),
--cast(orders2.DLActualArrive as date)) [Delivery Date],
min(isnull(cast(sysad.AD as date),orders2.DLActualArrive)) as [First POD Date]

FROM dbo.tagnet_appointmentSPN_Orders Orders

INNER JOIN  dbo.tagnet_AppointmentSPN_Partners Par
ON Par.PartnerID = Orders.PartnerID


left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = orders.PartnerID


outer apply (SELECT  Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders sysad
join dbo.tagnet_appointmentSPN_Orders ord3
on sysad.JobRecId = ord3.JobRecID AND sysad.NewOrderStateId = Ord3.OrderState 
where  ord3.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
AND ord3.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117') --Claim Denied)
GROUP BY ord3.PartnerPrimaryOrderID) sysad


LEFT JOIN (SELECT ord.PartnerPrimaryOrderID, min(ord.DLActualArrive) as [DLActualArrive]
FROM dbo.tagnet_appointmentSPN_Orders Ord
where ord.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117' --Claim Denied)
)
GROUP BY ord.PartnerPrimaryOrderID) orders2
ON orders.PartnerPrimaryOrderID = Orders2.PartnerPrimaryOrderID


WHERE OrderState not IN('10', --Canceled Delivery
'26', --Completed (NO POD)
'62', --Ghost Order
'82') --Ignore Child) -- Delivered and Approved

and orders.PartnerID not in ('999', '9', '3', '9263')
and isnull(sysad.AD, orders2.DLActualArrive) >>= '2016-01-01'

--and isnull(sysad.AD, orders2.DLActualArrive) >>= getdate()-1200


GROUP BY
Par.PartnerName,
par.partnerid

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT
--isnull(masp.MasterPartnerName, par.PartnerName) as [MasterPartnerName],
par.PartnerName as [Partnername],
par.PartnerID,
count(orders.PartnerPrimaryOrderID) [count of PRO]
--isnull(cast(sysad.AD as date),
--cast(orders2.DLActualArrive as date)) [Delivery Date],
--min(isnull(cast(sysad.AD as date),orders2.DLActualArrive)) as [First POD Date]

FROM dbo.tagnet_appointmentSPN_Orders Orders

INNER JOIN  dbo.tagnet_AppointmentSPN_Partners Par
ON Par.PartnerID = Orders.PartnerID


left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = orders.PartnerID


outer apply (SELECT  Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders sysad
join dbo.tagnet_appointmentSPN_Orders ord3
on sysad.JobRecId = ord3.JobRecID AND sysad.NewOrderStateId = Ord3.OrderState 
where  ord3.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
AND ord3.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117') --Claim Denied)
GROUP BY ord3.PartnerPrimaryOrderID) sysad


LEFT JOIN (SELECT ord.PartnerPrimaryOrderID, min(ord.DLActualArrive) as [DLActualArrive]
FROM dbo.tagnet_appointmentSPN_Orders Ord
where ord.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117' --Claim Denied)
)
GROUP BY ord.PartnerPrimaryOrderID) orders2
ON orders.PartnerPrimaryOrderID = Orders2.PartnerPrimaryOrderID


WHERE OrderState not IN('10', --Canceled Delivery
'26', --Completed (NO POD)
'62', --Ghost Order
'82') --Ignore Child) -- Delivered and Approved

and orders.PartnerID not in ('999', '9', '3', '9263')
and isnull(sysad.AD, orders2.DLActualArrive) >>= <[Parameters].[Parameter 1]>
and isnull(sysad.AD, orders2.DLActualArrive) <<= <[Parameters].[Parameter 2]>
--and isnull(sysad.AD, orders2.DLActualArrive) >>= getdate()-1200


GROUP BY
Par.PartnerName,
par.partnerid

-- ===== [3] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
--isnull(masp.MasterPartnerName, par.PartnerName) as [MasterPartnerName],
par.PartnerName as [Partnername],
par.PartnerID,
--orders.PartnerPrimaryOrderID [ProNumber],
--isnull(cast(sysad.AD as date),
--cast(orders2.DLActualArrive as date)) [Delivery Date],
min(isnull(cast(sysad.AD as date),orders2.DLActualArrive)) as [First POD Date]

FROM dbo.tagnet_appointmentSPN_Orders Orders

INNER JOIN  dbo.tagnet_AppointmentSPN_Partners Par
ON Par.PartnerID = Orders.PartnerID


left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = orders.PartnerID


outer apply (SELECT  Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders sysad
join dbo.tagnet_appointmentSPN_Orders ord3
on sysad.JobRecId = ord3.JobRecID AND sysad.NewOrderStateId = Ord3.OrderState 
where  ord3.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
AND ord3.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117') --Claim Denied)
GROUP BY ord3.PartnerPrimaryOrderID) sysad


LEFT JOIN (SELECT ord.PartnerPrimaryOrderID, min(ord.DLActualArrive) as [DLActualArrive]
FROM dbo.tagnet_appointmentSPN_Orders Ord
where ord.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117' --Claim Denied)
)
GROUP BY ord.PartnerPrimaryOrderID) orders2
ON orders.PartnerPrimaryOrderID = Orders2.PartnerPrimaryOrderID


WHERE OrderState not IN('10', --Canceled Delivery
'26', --Completed (NO POD)
'62', --Ghost Order
'82') --Ignore Child) -- Delivered and Approved

and orders.PartnerID not in ('999', '9', '3', '9263')
and isnull(sysad.AD, orders2.DLActualArrive) >>= '2016-01-01'

--and isnull(sysad.AD, orders2.DLActualArrive) >>= getdate()-1200


GROUP BY
Par.PartnerName,
par.partnerid

-- ===== [4] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT
--isnull(masp.MasterPartnerName, par.PartnerName) as [MasterPartnerName],
par.PartnerName as [Partnername],
par.PartnerID,
count(orders.PartnerPrimaryOrderID) [count of PRO]
--isnull(cast(sysad.AD as date),
--cast(orders2.DLActualArrive as date)) [Delivery Date],
--min(isnull(cast(sysad.AD as date),orders2.DLActualArrive)) as [First POD Date]

FROM dbo.tagnet_appointmentSPN_Orders Orders

INNER JOIN  dbo.tagnet_AppointmentSPN_Partners Par
ON Par.PartnerID = Orders.PartnerID


left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = orders.PartnerID


outer apply (SELECT  Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders sysad
join dbo.tagnet_appointmentSPN_Orders ord3
on sysad.JobRecId = ord3.JobRecID AND sysad.NewOrderStateId = Ord3.OrderState 
where  ord3.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
AND ord3.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117') --Claim Denied)
GROUP BY ord3.PartnerPrimaryOrderID) sysad


LEFT JOIN (SELECT ord.PartnerPrimaryOrderID, min(ord.DLActualArrive) as [DLActualArrive]
FROM dbo.tagnet_appointmentSPN_Orders Ord
where ord.Orderstate IN('5', --Delivered and Approved
'7', --Disposal Resolved
'9', --Confirmed Returned
'16', --Claims
'58', --LINEHAUL_RETURN
'62', --Ghost Order
'66', --Original Returned
'68', --Claim Property Damage
'69', --Claim Property Damage Resolved
'70', --Claims Resolved
'73', --To Be Disposed
'79', --Pending Claims
'115', --Claim Rec’d
'116', --Claim Allocated to Provider
'117' --Claim Denied)
)
GROUP BY ord.PartnerPrimaryOrderID) orders2
ON orders.PartnerPrimaryOrderID = Orders2.PartnerPrimaryOrderID


WHERE OrderState not IN('10', --Canceled Delivery
'26', --Completed (NO POD)
'62', --Ghost Order
'82') --Ignore Child) -- Delivered and Approved

and orders.PartnerID not in ('999', '9', '3', '9263')
and isnull(sysad.AD, orders2.DLActualArrive) >>= <[Parameters].[Parameter 1]>
and isnull(sysad.AD, orders2.DLActualArrive) <<= <[Parameters].[Parameter 2]>
--and isnull(sysad.AD, orders2.DLActualArrive) >>= getdate()-1200


GROUP BY
Par.PartnerName,
par.partnerid

