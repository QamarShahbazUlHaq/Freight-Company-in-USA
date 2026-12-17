-- Custom SQL extracted from Tableau workbook: Married Orders
-- Project: Customer Service   Workbook ID: f72b0be0-8bf7-435c-bb2b-b84f29086397
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: MarriedOrders | Custom SQL query: Custom SQL Query =====
select * from audit.vw_married_orders mo
outer apply (select top 1 jobtype as ParentJobType from dbo.tagnet_appointmentspn_orders o where mo.parent_partner_id = o.PartnerID and mo.parent_pro = o.PartnerPrimaryOrderID order by CreatedDate desc) parentJob
outer apply (select top 1 jobtype as ChildJobType from dbo.tagnet_appointmentspn_orders o where mo.child_partner_id = o.PartnerID and mo.child_pro = o.PartnerPrimaryOrderID order by CreatedDate desc) ChildJob

-- ===== [2] Data source: MarriedOrders | Custom SQL query: Custom SQL Query =====
select * from audit.vw_married_orders mo
outer apply (select top 1 jobtype as ParentJobType from dbo.tagnet_appointmentspn_orders o where mo.parent_partner_id = o.PartnerID and mo.parent_pro = o.PartnerPrimaryOrderID order by CreatedDate desc) parentJob
outer apply (select top 1 jobtype as ChildJobType from dbo.tagnet_appointmentspn_orders o where mo.child_partner_id = o.PartnerID and mo.child_pro = o.PartnerPrimaryOrderID order by CreatedDate desc) ChildJob

