-- Custom SQL extracted from Tableau workbook: ReScheduling Codes Report
-- Project: Delivery   Workbook ID: 0829b03c-fbb3-468b-8d66-122f8d76ff60
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT CAST(ordnotes.notedate as Date) [NoteDate], 
poh.DateAdded, 
ordnotes.PartnerPrimaryOrderID, 
ISNULL(mpar.masterpartnername, par.PartnerName) [Customer], 
ordnotes.PartnerID, fc.ServiceProviderID [Fc], 
ordnotes.notecode, 
ordnotes.username, 
ordnotes.note,

CASE
	when pickup.DriverUsername is null then dr.DriverUsername
	ELSE pickup.DriverUsername
	END as DriverUsername,


CASE
	when pickup.Route is null then dr.Route
	ELSE pickup.Route
	END as Route

FROM dbo.tagnet_appointmentSPN_ordernotes ordnotes
/*
LEFT JOIN dbo.tagnet_appointmentSPN_orders ord
ON ord.PartnerPrimaryOrderID = ordnotes.PartnerPrimaryOrderID*/

LEFT JOIN dbo.tagnet_appointmentSPN_Partners par
ON par.PartnerID = ordnotes.PartnerID

LEFT JOIN dbo.tagnet_appointmentSPN_PartnerOrderHeaders poh
ON poh.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerID2MasterPartner mpar
ON mpar.PartnerID = ordnotes.PartnerID


outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
) ) fc

OUTER APPLY (SELECT top 1 DriverUsername,route FROM [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] INF
				WHERE PartnerPrimaryOrderID = ordnotes.PartnerPrimaryOrderID
				AND JobType = 'PICKUP'  
				AND (INF.DriverUsername is not null or inf.Route is not null)) pickup

outer apply (select top 1 DriverUsername, route from [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] INF
				WHERE INF.PartnerPrimaryOrderID = ordnotes.PartnerPrimaryOrderID
				AND JobType = 'Delivery'
				AND (INF.DriverUsername is not null or inf.Route is not null)) dr


WHERE NoteCode IN('ED','CC','WI','SR','NA','RI', 'TB')
--and poh.partnerprimaryorderid = '1000U1953680'
--AND CAST(ordnotes.notedate as date) = CAST(getdate()-1 as date)
--AND mpar.MasterPartnerName = 'Crate and Barrel'

GROUP BY 
ordnotes.PartnerPrimaryOrderID,
mpar.masterpartnername, 
par.PartnerName, 
ordnotes.notecode, 
CAST(ordnotes.notedate as date),
ordnotes.note,
fc.ServiceProviderID,
poh.DateAdded,
ordnotes.username, 
ordnotes.PartnerID,
pickup.DriverUsername,
dr.DriverUsername,
dr.Route,
pickup.Route

--order by notecode

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT CAST(ordnotes.notedate as Date) [NoteDate], 
poh.DateAdded, 
ordnotes.PartnerPrimaryOrderID, 
ISNULL(mpar.masterpartnername, par.PartnerName) [Customer], 
ordnotes.PartnerID, fc.ServiceProviderID [Fc], 
ordnotes.notecode, 
ordnotes.username, 
ordnotes.note,

CASE
	when pickup.DriverUsername is null then dr.DriverUsername
	ELSE pickup.DriverUsername
	END as DriverUsername,


CASE
	when pickup.Route is null then dr.Route
	ELSE pickup.Route
	END as Route

FROM dbo.tagnet_appointmentSPN_ordernotes ordnotes
/*
LEFT JOIN dbo.tagnet_appointmentSPN_orders ord
ON ord.PartnerPrimaryOrderID = ordnotes.PartnerPrimaryOrderID*/

LEFT JOIN dbo.tagnet_appointmentSPN_Partners par
ON par.PartnerID = ordnotes.PartnerID

LEFT JOIN dbo.tagnet_appointmentSPN_PartnerOrderHeaders poh
ON poh.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerID2MasterPartner mpar
ON mpar.PartnerID = ordnotes.PartnerID


outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
) ) fc

OUTER APPLY (SELECT top 1 DriverUsername,route FROM [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] INF
				WHERE PartnerPrimaryOrderID = ordnotes.PartnerPrimaryOrderID
				AND JobType = 'PICKUP'  
				AND (INF.DriverUsername is not null or inf.Route is not null)) pickup

outer apply (select top 1 DriverUsername, route from [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] INF
				WHERE INF.PartnerPrimaryOrderID = ordnotes.PartnerPrimaryOrderID
				AND JobType = 'Delivery'
				AND (INF.DriverUsername is not null or inf.Route is not null)) dr


WHERE NoteCode IN('ED','CC','WI','SR','NA','RI', 'TB')
--and poh.partnerprimaryorderid = '1000U1953680'
--AND CAST(ordnotes.notedate as date) = CAST(getdate()-1 as date)
--AND mpar.MasterPartnerName = 'Crate and Barrel'

GROUP BY 
ordnotes.PartnerPrimaryOrderID,
mpar.masterpartnername, 
par.PartnerName, 
ordnotes.notecode, 
CAST(ordnotes.notedate as date),
ordnotes.note,
fc.ServiceProviderID,
poh.DateAdded,
ordnotes.username, 
ordnotes.PartnerID,
pickup.DriverUsername,
dr.DriverUsername,
dr.Route,
pickup.Route

--order by notecode

-- ===== [3] Data source: NoteCode Cnt | Custom SQL query: Custom SQL Query =====
SELECT
'Deliveries' [Type],
c.partnerID,
isnull(masp.MasterPartnerName, partners.PartnerName) as [Customer],
cast(a.EventDate as date) AS [Date],
'D' NoteCode,
orde.ServiceProviderID as [FC],
count(c.PartnerPrimaryOrderID) [Count]

FROM tagnet_AppointmentDispatchSPN_DailyResources a
INNER JOIN tagnet_AppointmentDispatchSPN_Job2Resource b
ON a.[ResourceID] = b.[ResourceID]
INNER JOIN tagnet_AppointmentSPN_Orders c
ON b.JobRecID = c.JobRecID

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = c.PartnerID
left join dbo.tagnet_AppointmentSPN_Partners as partners
on partners.PartnerID = c.PartnerID


outer apply (select top 1 fc.serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = c.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
WHERE ISNULL(MasterSPCode, '' ) <<>> '')
) orde

WHERE --CAST(a.EventDate as date) = CAST(getdate()-1 as date)
 c.JobType ='DELIVERY'
AND c.OrderState NOT IN (10,50,82)
AND c.PartnerID NOT IN (3,999,99,9263)
AND CAST(a.eventdate as date) >>= <[Parameters].[Parameter 1]>
AND CAST(a.eventdate as date) <<= <[Parameters].[Parameter 2]>


GROUP BY
a.EventDate,
c.partnerID,
orde.ServiceProviderID,
masp.MasterPartnerName,
partners.PartnerName

UNION ALL

SELECT
'Notes' [Type],
ordnotes.PartnerID,
isnull(masp.MasterPartnerName, partners.PartnerName) as [Customer],
CAST(ordnotes.notedate as Date) [Date],
ordnotes.notecode,
fc.ServiceProviderID [Fc],
count(DISTINCT ordnotes.PartnerPrimaryOrderID) as [count]

FROM dbo.tagnet_appointmentSPN_ordernotes ordnotes

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = ordnotes.PartnerID
left join dbo.tagnet_AppointmentSPN_Partners as partners
on partners.PartnerID = ordnotes.PartnerID

outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
WHERE ISNULL(MasterSPCode, '' ) <<>> ''
) ) fc

WHERE NoteCode IN('ED','CC','WI','SR','NA','RI')
AND CAST(ordnotes.notedate as date) >>= <[Parameters].[Parameter 1]>
AND CAST(ordnotes.notedate as date) <<= <[Parameters].[Parameter 2]>
GROUP BY
ordnotes.notecode,
CAST(ordnotes.notedate as date),
ordnotes.note,
fc.ServiceProviderID,
ordnotes.username,
ordnotes.PartnerID,
masp.MasterPartnerName,
partners.PartnerName

-- ===== [4] Data source: NoteCode Cnt | Custom SQL query: Custom SQL Query =====
SELECT
'Deliveries' [Type],
c.partnerID,
isnull(masp.MasterPartnerName, partners.PartnerName) as [Customer],
cast(a.EventDate as date) AS [Date],
'D' NoteCode,
orde.ServiceProviderID as [FC],
count(c.PartnerPrimaryOrderID) [Count]

FROM tagnet_AppointmentDispatchSPN_DailyResources a
INNER JOIN tagnet_AppointmentDispatchSPN_Job2Resource b
ON a.[ResourceID] = b.[ResourceID]
INNER JOIN tagnet_AppointmentSPN_Orders c
ON b.JobRecID = c.JobRecID

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = c.PartnerID
left join dbo.tagnet_AppointmentSPN_Partners as partners
on partners.PartnerID = c.PartnerID


outer apply (select top 1 fc.serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = c.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
WHERE ISNULL(MasterSPCode, '' ) <<>> '')
) orde

WHERE --CAST(a.EventDate as date) = CAST(getdate()-1 as date)
 c.JobType ='DELIVERY'
AND c.OrderState NOT IN (10,50,82)
AND c.PartnerID NOT IN (3,999,99,9263)
AND CAST(a.eventdate as date) >>= <[Parameters].[Parameter 1]>
AND CAST(a.eventdate as date) <<= <[Parameters].[Parameter 2]>


GROUP BY
a.EventDate,
c.partnerID,
orde.ServiceProviderID,
masp.MasterPartnerName,
partners.PartnerName

UNION ALL

SELECT
'Notes' [Type],
ordnotes.PartnerID,
isnull(masp.MasterPartnerName, partners.PartnerName) as [Customer],
CAST(ordnotes.notedate as Date) [Date],
ordnotes.notecode,
fc.ServiceProviderID [Fc],
count(DISTINCT ordnotes.PartnerPrimaryOrderID) as [count]

FROM dbo.tagnet_appointmentSPN_ordernotes ordnotes

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = ordnotes.PartnerID
left join dbo.tagnet_AppointmentSPN_Partners as partners
on partners.PartnerID = ordnotes.PartnerID

outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
WHERE ISNULL(MasterSPCode, '' ) <<>> ''
) ) fc

WHERE NoteCode IN('ED','CC','WI','SR','NA','RI')
AND CAST(ordnotes.notedate as date) >>= <[Parameters].[Parameter 1]>
AND CAST(ordnotes.notedate as date) <<= <[Parameters].[Parameter 2]>
GROUP BY
ordnotes.notecode,
CAST(ordnotes.notedate as date),
ordnotes.note,
fc.ServiceProviderID,
ordnotes.username,
ordnotes.PartnerID,
masp.MasterPartnerName,
partners.PartnerName

