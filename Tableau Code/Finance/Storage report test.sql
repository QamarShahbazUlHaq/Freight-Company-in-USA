-- Custom SQL extracted from Tableau workbook: Storage report test
-- Project: Finance   Workbook ID: cc08b7a7-bd0e-4c99-b9a6-fc0c787c6b53
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Consulta SQL personalizada (tagnet_reporting) | Custom SQL query: Consulta SQL personalizada =====
select distinct 
resources.partner_primary_order_id,
resources.Partner_name,
resources.fcp,
resources.order_state,
resources.Zone,
resources.qty_onboarded,
resources.dl_zip_code,
resources.re_date,
resources.first_available_date_fa,
resources.scheduled_on,
resources.delivery_date_scheduled,
DL.ddate [Delivery Date],
datediff(DAY,resources.re_date,DL.ddate) [RE to Del],
tim.Hastimely,
offered_date_1,
offered_date_2,
offered_date_3,
offered_date_4,
offered_date_5,
offered_date_6


--,resources.*

from cache.timely2 tim

inner join [cache].[Timely_Resorces_Test] resources on resources.[partner_primary_order_id] = tim.[Partnerprimaryorderid] 
                                              and tim.delivery_date_scheduled = resources.delivery_date_scheduled

cross apply (select ede.partnerprimaryorderid, max (ede.ddate) ddate from cache.Scorecard_EDemand ede 
			where ede.partnerprimaryorderid = tim.[Partnerprimaryorderid]
			group by EDE.partnerprimaryorderid) DL

where 1 = 1
and dl.ddate >>= <[Parameters].[Parámetro 1]>
and dl.ddate <<= <[Parameters].[Parámetro 2]>

-- ===== [2] Data source: Consulta SQL personalizada (tagnet_reporting) | Custom SQL query: Consulta SQL personalizada =====
select distinct 
resources.partner_primary_order_id,
resources.Partner_name,
resources.fcp,
resources.order_state,
resources.Zone,
resources.qty_onboarded,
resources.dl_zip_code,
resources.re_date,
resources.first_available_date_fa,
resources.scheduled_on,
resources.delivery_date_scheduled,
DL.ddate [Delivery Date],
datediff(DAY,resources.re_date,DL.ddate) [RE to Del],
tim.Hastimely,
offered_date_1,
offered_date_2,
offered_date_3,
offered_date_4,
offered_date_5,
offered_date_6


--,resources.*

from cache.timely2 tim

inner join [cache].[Timely_Resorces_Test] resources on resources.[partner_primary_order_id] = tim.[Partnerprimaryorderid] 
                                              and tim.delivery_date_scheduled = resources.delivery_date_scheduled

cross apply (select ede.partnerprimaryorderid, max (ede.ddate) ddate from cache.Scorecard_EDemand ede 
			where ede.partnerprimaryorderid = tim.[Partnerprimaryorderid]
			group by EDE.partnerprimaryorderid) DL

where 1 = 1
and dl.ddate >>= <[Parameters].[Parámetro 1]>
and dl.ddate <<= <[Parameters].[Parámetro 2]>

