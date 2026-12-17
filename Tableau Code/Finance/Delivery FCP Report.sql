-- Custom SQL extracted from Tableau workbook: Delivery FCP Report
-- Project: Finance   Workbook ID: 3239b816-166f-4fbe-965a-5d34ad366849
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Consulta SQL personalizada (tagnet) | Custom SQL query: Consulta SQL personalizada =====
select distinct 
delivery.PartnerPrimaryOrderID,
ServiceProviderID as [Delivery FCP],
delivery.DLActualArrive as [Delivery Date],
delivery.CustomerInvoiceAmount Revenue,
delivery.ServicePartnerPayTotal DeliveryPay,
Expenses.TotalExpenses,
isnull(sspay.AccessorialCostAmount,0) as SpecialPay

from tagnet_AppointmentSPN_Orders delivery

Cross apply (select sum(ISNULL(ServicePartnerPayTotal,0)) TotalExpenses from tagnet_AppointmentSPN_Orders
	where PartnerPrimaryOrderID = delivery.PartnerPrimaryOrderID
) Expenses

Outer apply(select * from tagnet_AppointmentSPN_OrderAccessorials 
	where JobRecID = delivery.JobRecID and AccessorialCode in ('Special pay','SP -  RemoteLocation','SP - Fan','SP -  Subsidy','Special Pay - DO NOT USE')) sspay


where delivery.DLActualArrive >> <[Parameters].[Parámetro 1]>
and cast(delivery.DLActualArrive as date) <<= <[Parameters].[Parámetro 2]>
and delivery.JobType = 'DELIVERY'

