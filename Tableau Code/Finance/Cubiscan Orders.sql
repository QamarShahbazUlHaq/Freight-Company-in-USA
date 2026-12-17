-- Custom SQL extracted from Tableau workbook: Cubiscan Orders
-- Project: Finance   Workbook ID: ae56bf18-c94b-4406-8db6-3b8c8c30dc60
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: tagnet_Cubiscan_FreightDIMS+ (tagnet) | Custom SQL query: Custom SQL Query =====
SeLECT partnerprimaryorderid, SUM(qbft) as OriginalCubes FROM tagnet_AppointmentSPN_PartnerFreightItems
group by partnerprimaryorderID

-- ===== [2] Data source: tagnet_Cubiscan_FreightDIMS+ (tagnet) | Custom SQL query: Custom SQL Query =====
SeLECT partnerprimaryorderid, SUM(qbft) as OriginalCubes FROM tagnet_AppointmentSPN_PartnerFreightItems
group by partnerprimaryorderID

