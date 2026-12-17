-- Custom SQL extracted from Tableau workbook: DM Registration/Deliveries
-- Project: Sales   Workbook ID: fac7c64e-2490-4ade-bed7-8f51ce18724c
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Consulta SQL personalizada (tagnet) | Custom SQL query: Consulta SQL personalizada =====
SELECT DateAdded, PartnerID , COUNT(1) as Registration FROM tagnet_AppointmentSPN_PartnerOrderHeaders
WHERE 

DateAdded >> dateadd(month,-12,getdate())
AND PartnerID in (825,861,863,941,1000)

group by DateAdded, PartnerID

-- ===== [2] Data source: Consulta SQL personalizada (tagnet) (2) | Custom SQL query: Consulta SQL personalizada =====
SELECT DLActualArrive, PartnerID, COUNT(DISTINCT PartnerPrimaryOrderID) as Deliveries FROM tagnet_AppointmentSPN_Orders 
WHERE 
OrderState IN (5,26)
AND PartnerID in (825,861,863,941,1000)
AND DLActualArrive >> dateadd(month,-12,getdate())

group by DLActualArrive, PartnerID

