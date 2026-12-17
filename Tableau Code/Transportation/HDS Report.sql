-- Custom SQL extracted from Tableau workbook: HDS Report
-- Project: Transportation   Workbook ID: 8a1b258d-6a54-4833-a557-79f4c58d5736
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Consulta SQL personalizada (tagnet) | Custom SQL query: Consulta SQL personalizada =====
select
PartnerPrimaryOrderID [Pro #],
ServiceProviderID [FCP],
DriverUsername [HDS],
(case when DLActualArrive is null then DLActualDepart else DLActualArrive END) [Delivery Date],
JobType
--,*

from [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo]

where DLActualArrive BETWEEN <[Parameters].[Parámetro 1]> AND <[Parameters].[Parámetro 2]>
and ServiceProviderID != ''
and DriverUsername is not null

-- ===== [2] Data source: Consulta SQL personalizada (tagnet) | Custom SQL query: Consulta SQL personalizada =====
select
PartnerPrimaryOrderID [Pro #],
ServiceProviderID [FCP],
DriverUsername [HDS],
(case when DLActualArrive is null then DLActualDepart else DLActualArrive END) [Delivery Date],
JobType
--,*

from [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo]

where DLActualArrive BETWEEN <[Parameters].[Parámetro 1]> AND <[Parameters].[Parámetro 2]>
and ServiceProviderID != ''
and DriverUsername is not null

