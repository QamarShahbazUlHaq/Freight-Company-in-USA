-- Custom SQL extracted from Tableau workbook: AAFES Returns
-- Project: Customer Service   Workbook ID: 4d047aa6-430e-49ac-8844-8c3f7350be06
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
Select
Orders.PartnerPrimaryOrderID,
headers.DateAdded,
headers.Reference1,
headers.Reference2,
addr.Name as [Consignee],
orders.PartnerID,
addr.Address1 as [Consignee Address],
addr.state as [State],
addr.City as [City],
addr.Zipcode as [Zipcode],
--ref.reference,


STUFF((SELECT ', '+ ord2.OrderStatus
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.OrderStatus
FOR xml PATH ('')), 1, 1, ''
) OrderStatus

/*STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, ''
) ServiceLevel,*/



FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID


outer apply (SELECT  [PartnerID]
      ,[PartnerPrimaryOrderID]
      ,[ReferenceID]
      ,[Reference]
  FROM [tagnet].[dbo].[tagnet_AppointmentSPN_PartnerOrderAdditionalReferences] ref2
where  ref2.PartnerID = orders.PartnerID
  and ref2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID) as ref

outer apply (select top 1 PartnerPrimaryOrderID, DLName, DLAddress1
from dbo.tagnet_appointmentSPN_Orders orde
where orde.PartnerID = orders.PartnerID
and orde.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID) ord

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


LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID



left join dbo.tagnet_AppointmentSPN_OrderNotes as notes
on notes.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

--outer apply ( select OrderState
--from dbo.tagnet_appointmentSPN_Orders

outer apply(select top 1 PartnerPrimaryOrderID, pap.city, pap.state, pap.zipcode, pap.Address1, pap.Name
from dbo.tagnet_AppointmentSPN_PartnerAddressPoints as pap
WHERE pap.PartnerID = orders.partnerID
and pap.partnerprimaryorderID = orders.partnerprimaryorderID
AND addresstype = 'UL') addr

/*outer apply(select ome.*, o.partnerprimaryorderID
from dbo.tagnet_AppointmentSPN_OrderMovementEvents as ome
join dbo.tagnet_AppointmentSPN_Orders as o
on ome.JobRecID=o.JobRecID
where movEvents.MovementCode in ('Setonboardscan', 'SetTruckload', 'SetTruckunload', 'outfordelivery')
and movEvents.PartnerPrimaryOrderID= orders.PartnerPrimaryOrderID) movement*/



WHERE OrderState NOT IN (10,50,82)
AND Dateadded >>= '2021-05-01 00:00:00.000'
 and ref.Reference = 'Store'
  and ref.PartnerID IN('56', '263')
GROUP BY
Ref.Reference,
Orders.PartnerPrimaryOrderID,

ConfirmedDL.lastdl,
headers.Reference1,
headers.Reference2,
headers.DateAdded,
orders.PartnerID,
addr.City,
addr.state,
addr.Name,
addr.zipcode,
addr.Address1,

--ref.reference,
headers.DateAdded
--orders.orderstatus

