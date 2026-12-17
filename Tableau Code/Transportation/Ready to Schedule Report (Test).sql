-- Custom SQL extracted from Tableau workbook: Ready to Schedule Report (Test)
-- Project: Transportation   Workbook ID: acbb352a-4eab-4eee-ae58-d784fbe56728
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
select
orders.PartnerPrimaryOrderID as pro#,
partners.PartnerName as CustomerName,
aud2.AuditDate as EnterDate,
notes.NoteDate as lastcallcodedate,
notes.NoteCode as lastcallcode,
recentnote.NoteDate as lastnotedate,
recentnote.Note as LastNote,
isnull(re.NoteDate, isnote.NoteDate) as 'REDate or IS Date'
, LogText.LogDate
,Logtext.LogText
from tagnet_AppointmentSPN_Orders orders


left join tagnet_AppointmentSPN_Partners partners on orders.PartnerID = partners.PartnerID

cross apply (select top 1 JobRecId, auditdate from audit.SPNOrders 
where NewOrderStateId = 15 and orders.JobRecID = JobRecId
order by AuditDate desc) aud2
cross apply (select top 1 PartnerPrimaryOrderID, notedate, notecode, note from tagnet_AppointmentSPN_OrderNotes 
where NoteCode in ('1C', '2C', '3C', 'MC', '1T', '2T', '3T', 'MT', '1Q', '2Q', '3Q', 'MQ')
and orders.PartnerPrimaryOrderID = PartnerPrimaryOrderID 
order by notedate desc) notes
outer apply (select top 1 notedate, note from tagnet_AppointmentSPN_OrderNotes 
where orders.partnerprimaryorderid = PartnerPrimaryOrderID
order by NoteDate desc) recentnote
outer apply (select top 1 notedate from tagnet_AppointmentSPN_OrderNotes
where notecode='RE' and orders.partnerprimaryorderid = PartnerPrimaryOrderID
order by NoteDate desc) re
outer apply (select top 1 notedate from tagnet_AppointmentSPN_OrderNotes
where notecode='IS' and orders.partnerprimaryorderid = PartnerPrimaryOrderID
order by NoteDate desc) isnote
outer apply (select auditlog.LogDate, auditlog.logtext from tagnet_AppointmentSPN_auditlog auditlog where auditlog.LogText like '%snooze%' and orders.JobRecID = auditlog.JobRecID) Logtext


/* cross apply (select top 1 
			case when isnull(LastStateChange, LastUpdate) <<= LastUpdate then lastupdate ELSE LastStateChange END as MaxDate,
			OrderStatus as CurrentState, DLname as ConsigneeName
			from tagnet_AppointmentSPN_Orders orders2
			where orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			order by MaxDate desc) Details
 */

/* outer apply (select aud2.AuditDate from audit.SPNOrders aud2 where orders.JobRecId = aud2.JobRecId
and aud2.NewOrderStateId = 15
) aud2 */


where orders.OrderState = 15
AND JobType = 'DELIVERY'
and DATEDIFF(hour, aud2.AuditDate, GETDATE()) >>= 24
and DATEDIFF(hour, notes.NoteDate, GETDATE()) >>= 24

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
select
orders.PartnerPrimaryOrderID as pro#,
partners.PartnerName as CustomerName,
aud2.AuditDate as EnterDate,
notes.NoteDate as lastcallcodedate,
notes.NoteCode as lastcallcode,
recentnote.NoteDate as lastnotedate,
recentnote.Note as LastNote,
isnull(re.NoteDate, isnote.NoteDate) as 'REDate or IS Date'
, LogText.LogDate
,Logtext.LogText
from tagnet_AppointmentSPN_Orders orders


left join tagnet_AppointmentSPN_Partners partners on orders.PartnerID = partners.PartnerID

cross apply (select top 1 JobRecId, auditdate from audit.SPNOrders 
where NewOrderStateId = 15 and orders.JobRecID = JobRecId
order by AuditDate desc) aud2
cross apply (select top 1 PartnerPrimaryOrderID, notedate, notecode, note from tagnet_AppointmentSPN_OrderNotes 
where NoteCode in ('1C', '2C', '3C', 'MC', '1T', '2T', '3T', 'MT', '1Q', '2Q', '3Q', 'MQ')
and orders.PartnerPrimaryOrderID = PartnerPrimaryOrderID 
order by notedate desc) notes
outer apply (select top 1 notedate, note from tagnet_AppointmentSPN_OrderNotes 
where orders.partnerprimaryorderid = PartnerPrimaryOrderID
order by NoteDate desc) recentnote
outer apply (select top 1 notedate from tagnet_AppointmentSPN_OrderNotes
where notecode='RE' and orders.partnerprimaryorderid = PartnerPrimaryOrderID
order by NoteDate desc) re
outer apply (select top 1 notedate from tagnet_AppointmentSPN_OrderNotes
where notecode='IS' and orders.partnerprimaryorderid = PartnerPrimaryOrderID
order by NoteDate desc) isnote
outer apply (select auditlog.LogDate, auditlog.logtext from tagnet_AppointmentSPN_auditlog auditlog where auditlog.LogText like '%snooze%' and orders.JobRecID = auditlog.JobRecID) Logtext


/* cross apply (select top 1 
			case when isnull(LastStateChange, LastUpdate) <<= LastUpdate then lastupdate ELSE LastStateChange END as MaxDate,
			OrderStatus as CurrentState, DLname as ConsigneeName
			from tagnet_AppointmentSPN_Orders orders2
			where orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			order by MaxDate desc) Details
 */

/* outer apply (select aud2.AuditDate from audit.SPNOrders aud2 where orders.JobRecId = aud2.JobRecId
and aud2.NewOrderStateId = 15
) aud2 */


where orders.OrderState = 15
AND JobType = 'DELIVERY'
and DATEDIFF(hour, aud2.AuditDate, GETDATE()) >>= 24
and DATEDIFF(hour, notes.NoteDate, GETDATE()) >>= 24

