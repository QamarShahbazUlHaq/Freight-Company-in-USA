-- Custom SQL extracted from Tableau workbook: Catamaran Full Data
-- Project: Customer Service   Workbook ID: b1eddb41-e901-4648-80ce-e700e780b9e8
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT [tagnet_Catamaran_AuditLog].[Id] AS [Id],
  [tagnet_Catamaran_AuditLog].[UserName] AS [UserName],
  [tagnet_Catamaran_AuditLog].[Action] AS [Action],
  [tagnet_Catamaran_AuditLog].[CreatedDate] AS [CreatedDate],
  [tagnet_Catamaran_AuditLog].[PartnerID] AS [PartnerID (tagnet_Catamaran_AuditLog)],
  [tagnet_Catamaran_AuditLog].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [tagnet_Catamaran_AuditLog].[OrderAttributeID] AS [OrderAttributeID],
  [tagnet_Catamaran_AuditLog].[Source] AS [Source]
FROM [dbo].[tagnet_Catamaran_AuditLog] [tagnet_Catamaran_AuditLog]
--where CreatedDate >>=<[Parameters].[Parameter 1]>
--and CreatedDate << <[Parameters].[Parameter 2]>

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query2 =====
select
uname.UserName,
cast(uname.NoteDate as date) as edate,
--aude.ltex,
count (distinct uname.PartnerPrimaryOrderId) as cpro,
uname.PartnerPrimaryOrderID,
--uname.NoteCode,
uname.PartnerID
--uname.Note

from dbo.tagnet_AppointmentSPN_OrderNotes uname

/*inner join (select SUBSTRING(aud.LogText,1, charindex(aud.LogText,':')) as ltex
from tagnet_AppointmentSPN_AuditLog aud) aude
on aude.ltex = uname.username*/


inner join dbo.tagnet_Users usr
on usr.username = uname.Username

INNER JOIN tagnet_UserPagePermissions perm on uname.UserName = perm.userName

where uname.NoteDate >>= <[Parameters].[Parameter 1]>
and uname.NoteDate <<= <[Parameters].[Parameter 2]>
and  uname.Username not in ('GLORIA', 'Progistics', 'TAGNET', 'AAFES', 'ASN', 'abbyson1', 'CyFrtClub', 'CYMAX2020')

--and uname.username in ('kismith')

--and uname.partnerprimaryorderid = '735U1604804'

--and uname.NoteCode = 'ZN'

--and uname.username = 'masked_user'

--and uname.username like '%d%'

--and partnerid = 735

group by

uname.PartnerPrimaryOrderID,
uname.username,
cast(uname.NoteDate as date),
uname.PartnerID
--uname.NoteCode

-- ===== [3] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query3 =====
SELECT id, username, al.PartnerID, al3.CreatedDate, al2.CreatedDate [FirstResponse], DATEDIFF(hour, al3.CreatedDate, al2.CreatedDate) [Response]

FROM tagnet_Catamaran_AuditLog al



OUTER APPLY (SELECT TOP 1 createdDate 
			FROM tagnet_Catamaran_AuditLog al3
			WHERE al3.OrderAttributeID = al.OrderAttributeID
			AND al3.[Source] = 'portal'
			AND al3.[action] = 'Create Order Attribute'
			ORDER BY CreatedDate 
			) al3

OUTER APPLY (SELECT TOP 1 createdDate 
			FROM tagnet_Catamaran_AuditLog al2
			WHERE al2.OrderAttributeID = al.OrderAttributeID
			AND al2.[Source] = 'Tagnet'
			AND al2.[action] = 'Sent a Message'
			and al2.CreatedDate >>= al3.CreatedDate
			ORDER BY CreatedDate 
			) al2

WHERE al3.CreatedDate is not null


and al2.CreatedDate BETWEEN <[Parameters].[Parameter 1]> AND <[Parameters].[Parameter 2]>

-- ===== [4] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT orders.PartnerPrimaryOrderID, orders.PartnerID, onbscan.onb
FROM dbo.tagnet_appointmentSPN_ORders orders


LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

where onbscan.onb between  <[Parameters].[Parameter 1]> and <[Parameters].[Parameter 2]>
and  OrderState NOT IN (10,50,82)
--and orders.PartnerPrimaryOrderID IN('263U1089301')
GROUP BY orders.PartnerPrimaryOrderID, orders.PartnerID, onbscan.onb

-- ===== [5] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query4 =====
select
uname.UserName,
cast(uname.NoteDate as date) as edate,
--aude.ltex,
count (distinct uname.PartnerPrimaryOrderId) as cpro,
uname.PartnerPrimaryOrderID,
--uname.NoteCode,
uname.PartnerID
--uname.Note

from dbo.tagnet_AppointmentSPN_OrderNotes uname

/*inner join (select SUBSTRING(aud.LogText,1, charindex(aud.LogText,':')) as ltex
from tagnet_AppointmentSPN_AuditLog aud) aude
on aude.ltex = uname.username*/


inner join dbo.tagnet_Users usr
on usr.username = uname.Username

INNER JOIN tagnet_UserPagePermissions perm on uname.UserName = perm.userName

where uname.NoteDate >>= <[Parameters].[Parameter 1]>
and uname.NoteDate <<= <[Parameters].[Parameter 2]>
and  uname.Username not in ('GLORIA', 'Progistics', 'TAGNET', 'AAFES', 'ASN', 'abbyson1', 'CyFrtClub', 'CYMAX2020')

--and uname.username in ('kismith')

--and uname.partnerprimaryorderid = '735U1604804'

--and uname.NoteCode = 'ZN'

--and uname.username = 'masked_user'

--and uname.username like '%d%'

--and partnerid = 735

group by

uname.PartnerPrimaryOrderID,
uname.username,
cast(uname.NoteDate as date),
uname.PartnerID
--uname.NoteCode

-- ===== [6] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT [tagnet_Catamaran_AuditLog].[Id] AS [Id],
  [tagnet_Catamaran_AuditLog].[UserName] AS [UserName],
  [tagnet_Catamaran_AuditLog].[Action] AS [Action],
  [tagnet_Catamaran_AuditLog].[CreatedDate] AS [CreatedDate],
  [tagnet_Catamaran_AuditLog].[PartnerID] AS [PartnerID (tagnet_Catamaran_AuditLog)],
  [tagnet_Catamaran_AuditLog].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [tagnet_Catamaran_AuditLog].[OrderAttributeID] AS [OrderAttributeID],
  [tagnet_Catamaran_AuditLog].[Source] AS [Source]
FROM [dbo].[tagnet_Catamaran_AuditLog] [tagnet_Catamaran_AuditLog]
--where CreatedDate >>=<[Parameters].[Parameter 1]>
--and CreatedDate << <[Parameters].[Parameter 2]>

-- ===== [7] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query2 =====
select
uname.UserName,
cast(uname.NoteDate as date) as edate,
--aude.ltex,
count (distinct uname.PartnerPrimaryOrderId) as cpro,
uname.PartnerPrimaryOrderID,
--uname.NoteCode,
uname.PartnerID
--uname.Note

from dbo.tagnet_AppointmentSPN_OrderNotes uname

/*inner join (select SUBSTRING(aud.LogText,1, charindex(aud.LogText,':')) as ltex
from tagnet_AppointmentSPN_AuditLog aud) aude
on aude.ltex = uname.username*/


inner join dbo.tagnet_Users usr
on usr.username = uname.Username

INNER JOIN tagnet_UserPagePermissions perm on uname.UserName = perm.userName

where uname.NoteDate >>= <[Parameters].[Parameter 1]>
and uname.NoteDate <<= <[Parameters].[Parameter 2]>
and  uname.Username not in ('GLORIA', 'Progistics', 'TAGNET', 'AAFES', 'ASN', 'abbyson1', 'CyFrtClub', 'CYMAX2020')

--and uname.username in ('kismith')

--and uname.partnerprimaryorderid = '735U1604804'

--and uname.NoteCode = 'ZN'

--and uname.username = 'masked_user'

--and uname.username like '%d%'

--and partnerid = 735

group by

uname.PartnerPrimaryOrderID,
uname.username,
cast(uname.NoteDate as date),
uname.PartnerID
--uname.NoteCode

-- ===== [8] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query4 =====
select
uname.UserName,
cast(uname.NoteDate as date) as edate,
--aude.ltex,
count (distinct uname.PartnerPrimaryOrderId) as cpro,
uname.PartnerPrimaryOrderID,
--uname.NoteCode,
uname.PartnerID
--uname.Note

from dbo.tagnet_AppointmentSPN_OrderNotes uname

/*inner join (select SUBSTRING(aud.LogText,1, charindex(aud.LogText,':')) as ltex
from tagnet_AppointmentSPN_AuditLog aud) aude
on aude.ltex = uname.username*/


inner join dbo.tagnet_Users usr
on usr.username = uname.Username

INNER JOIN tagnet_UserPagePermissions perm on uname.UserName = perm.userName

where uname.NoteDate >>= <[Parameters].[Parameter 1]>
and uname.NoteDate <<= <[Parameters].[Parameter 2]>
and  uname.Username not in ('GLORIA', 'Progistics', 'TAGNET', 'AAFES', 'ASN', 'abbyson1', 'CyFrtClub', 'CYMAX2020')

--and uname.username in ('kismith')

--and uname.partnerprimaryorderid = '735U1604804'

--and uname.NoteCode = 'ZN'

--and uname.username = 'masked_user'

--and uname.username like '%d%'

--and partnerid = 735

group by

uname.PartnerPrimaryOrderID,
uname.username,
cast(uname.NoteDate as date),
uname.PartnerID
--uname.NoteCode

-- ===== [9] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query3 =====
SELECT id, username, al.PartnerID, al3.CreatedDate, al2.CreatedDate [FirstResponse], DATEDIFF(hour, al3.CreatedDate, al2.CreatedDate) [Response]

FROM tagnet_Catamaran_AuditLog al



OUTER APPLY (SELECT TOP 1 createdDate 
			FROM tagnet_Catamaran_AuditLog al3
			WHERE al3.OrderAttributeID = al.OrderAttributeID
			AND al3.[Source] = 'portal'
			AND al3.[action] = 'Create Order Attribute'
			ORDER BY CreatedDate 
			) al3

OUTER APPLY (SELECT TOP 1 createdDate 
			FROM tagnet_Catamaran_AuditLog al2
			WHERE al2.OrderAttributeID = al.OrderAttributeID
			AND al2.[Source] = 'Tagnet'
			AND al2.[action] = 'Sent a Message'
			and al2.CreatedDate >>= al3.CreatedDate
			ORDER BY CreatedDate 
			) al2

WHERE al3.CreatedDate is not null


and al2.CreatedDate BETWEEN <[Parameters].[Parameter 1]> AND <[Parameters].[Parameter 2]>

-- ===== [10] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT orders.PartnerPrimaryOrderID, orders.PartnerID, onbscan.onb
FROM dbo.tagnet_appointmentSPN_ORders orders


LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

where onbscan.onb between  <[Parameters].[Parameter 1]> and <[Parameters].[Parameter 2]>
and  OrderState NOT IN (10,50,82)
--and orders.PartnerPrimaryOrderID IN('263U1089301')
GROUP BY orders.PartnerPrimaryOrderID, orders.PartnerID, onbscan.onb

