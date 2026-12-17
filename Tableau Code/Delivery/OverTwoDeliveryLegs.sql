-- Custom SQL extracted from Tableau workbook: OverTwoDeliveryLegs
-- Project: Delivery   Workbook ID: 5a63816e-d211-416d-bda4-a23d9ef46605
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
ord.partnerprimaryorderid [PRONum],
headers.DateAdded,
ord.orderstatus as [Order Status],
ord.serviceproviderID as [FC],
count(ord.jobcontrolnumber) as [Delivery Legs]

FROM [tagnet].[dbo].[tagnet_AppointmentSPN_Orders] ord

inner join [tagnet].[dbo].[tagnet_AppointmentSPN_partnerorderheaders] headers
on headers.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

/*outer apply (select  top 1 max(serviceproviderID)
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ord.PartnerPrimaryOrderID
)  orde */


where ord.jobtype = 'delivery'
and ord.orderstatus not in ('Canceled/Ignore','Canceled Delivery')
and ord.ServiceProviderID not in ('CA032','CA001','TX099')
and ord.ServiceProviderID not in ('WA001')
AND ord.PartnerID NOT IN('999','3','9263', '99')
AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)
group by 
ord.partnerprimaryorderid,
headers.DateAdded,
ord.orderstatus,
ord.serviceproviderid

--having count(ord.JobControlNumber)>>3
--having count(ord.JobControlNumber)>>2
having count(ord.JobControlNumber)>>1

UNION
SELECT
ord.partnerprimaryorderid [PRONum],
headers.DateAdded,
ord.orderstatus as [Order Status],
ord.serviceproviderID as [FC],
count(ord.jobcontrolnumber) as [Delivery Legs]

FROM [tagnet].[dbo].[tagnet_AppointmentSPN_Orders] ord

inner join [tagnet].[dbo].[tagnet_AppointmentSPN_partnerorderheaders] headers
on headers.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

/*outer apply (select  top 1 max(serviceproviderID)
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ord.PartnerPrimaryOrderID
)  orde */


where ord.jobtype = 'delivery'
and ord.orderstatus not in ('Canceled/Ignore','Canceled Delivery')
and ord.ServiceProviderID in ('CA032','CA001','TX099')
--and ord.ServiceProviderID in ('WA001')
AND ord.PartnerID NOT IN('999','3','9263', '99')
AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)
group by 
ord.partnerprimaryorderid,
headers.DateAdded,
ord.orderstatus,
ord.serviceproviderid

--having count(ord.JobControlNumber)>>3
having count(ord.JobControlNumber)>>2
--having count(ord.JobControlNumber)>>1

UNION
SELECT
ord.partnerprimaryorderid [PRONum],
headers.DateAdded,
ord.orderstatus as [Order Status],
ord.serviceproviderID as [FC],
count(ord.jobcontrolnumber) as [Delivery Legs]

FROM [tagnet].[dbo].[tagnet_AppointmentSPN_Orders] ord

inner join [tagnet].[dbo].[tagnet_AppointmentSPN_partnerorderheaders] headers
on headers.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

/*outer apply (select  top 1 max(serviceproviderID)
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ord.PartnerPrimaryOrderID
)  orde */


where ord.jobtype = 'delivery'
and ord.orderstatus not in ('Canceled/Ignore','Canceled Delivery')
--and ord.ServiceProviderID in ('CA032','CA001','TX099')
and ord.ServiceProviderID in ('WA001')
AND ord.PartnerID NOT IN('999','3','9263', '99')
AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)
group by 
ord.partnerprimaryorderid,
headers.DateAdded,
ord.orderstatus,
ord.serviceproviderid

having count(ord.JobControlNumber)>>3
--having count(ord.JobControlNumber)>>2
--having count(ord.JobControlNumber)>>1

