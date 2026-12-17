-- Custom SQL extracted from Tableau workbook: Cubiscan Financial Revised
-- Project: Finance   Workbook ID: 16aa6667-82d6-4cb0-9815-54f98f6a584b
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

