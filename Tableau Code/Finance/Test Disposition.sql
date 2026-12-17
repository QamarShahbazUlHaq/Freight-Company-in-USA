-- Custom SQL extracted from Tableau workbook: Test Disposition
-- Project: Finance   Workbook ID: 8f27ffdc-eaac-4a46-a208-9621a3e26a5a
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Length of Time in Disposition | Custom SQL query: Custom SQL Query =====
select
audits.JobRecId,
orders.PartnerPrimaryOrderID,
orders.partnerid,
aud2.AuditDate as EnterDate,
audits.AuditDate LeaveDate,
DATEDIFF(day,aud2.AuditDate, audits.AuditDate) as DispositionDuration,
Details.MaxDate LastUpdatedDate,
orders.OrderStatus ChildOrderStatus,
Details.ConsigneeName,
Details.CurrentState LatestOrderStatus

from audit.SPNOrders audits

Left join (select jobrecID,PartnerPrimaryOrderID, OrderStatus, jobtype, PartnerID from tagnet_AppointmentSPN_Orders
where JobType = 'DELIVERY') orders on orders.JobRecID = audits.JobRecId
 
cross apply (select top 1 
			case when isnull(LastStateChange, LastUpdate) <<= LastUpdate then lastupdate ELSE LastStateChange END as MaxDate,
			OrderStatus as CurrentState, DLname as ConsigneeName
			from tagnet_AppointmentSPN_Orders orders2
			where orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			order by MaxDate desc) Details

outer apply (select aud2.AuditDate from audit.SPNOrders aud2 where audits.JobRecId = aud2.JobRecId
and aud2.NewOrderStateId = 60
) aud2


where audits.PrevOrderStateId = 60
--and audits.NewOrderStateId <<>> 60

and audits.AuditDate >> <[Parameters].[Parámetro 1]>
and cast(audits.AuditDate as date) <<= <[Parameters].[Parámetro 2]>

