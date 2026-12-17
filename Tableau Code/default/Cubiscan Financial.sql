-- Custom SQL extracted from Tableau workbook: Cubiscan Financial
-- Project: default   Workbook ID: fcd9ad41-c50b-4a53-9512-d23298f6ae30
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: tagnet_Cubiscan_FreightDIMS+ (tagnet) | Custom SQL query: Custom SQL Query =====
SeLECT partnerprimaryorderid, SUM(qbft) as OriginalCubes FROM tagnet_AppointmentSPN_PartnerFreightItems
group by partnerprimaryorderID

-- ===== [2] Data source: tagnet_Cubiscan_FreightDIMS+ (tagnet) | Custom SQL query: Custom SQL Query1 =====
select partnerid, PartnerName from tagnet_AppointmentSPN_Partners

-- ===== [3] Data source: tagnet_Cubiscan_FreightDIMS+ (tagnet) | Custom SQL query: Custom SQL Query =====
SeLECT partnerprimaryorderid, SUM(qbft) as OriginalCubes FROM tagnet_AppointmentSPN_PartnerFreightItems
group by partnerprimaryorderID

-- ===== [4] Data source: tagnet_Cubiscan_FreightDIMS+ (tagnet) | Custom SQL query: Custom SQL Query1 =====
select partnerid, PartnerName from tagnet_AppointmentSPN_Partners

