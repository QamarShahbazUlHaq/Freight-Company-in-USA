-- Custom SQL extracted from Tableau workbook: Abbyson - Delivery Report for Payment
-- Project: Finance   Workbook ID: 3efba37b-2bea-4158-98dd-99dfcef7c018
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT DISTINCT poh.PartnerID,
partners.PartnerName,
poh.PartnerPrimaryOrderID,
poh.Reference1 as SO,
poh.Reference2 as PO,
poh.DateAdded,
ISNULL(ql.Base, JSON_VALUE(QuoteResponseJSON,'$.data.LastMileCharge')) as Base,
ISNULL(ql.Beyond, JSON_VALUE(QuoteResponseJSON,'$.data.Beyond')) as Beyond,
ISNULL(ql.Transportation, JSON_VALUE(QuoteResponseJSON,'$.data.TransportationCharge')) as Transportation,
ISNULL(ql.FSC, JSON_VALUE(QuoteResponseJSON,'$.data.FuelSurcharge')) as FSC,
ql.FSC_Perc,
ql.Accessorials,
orders.DLName,
orders.DLState,
Orders.DLZipcode,
cast(pod.PODDate as date) as POD
FROM tagnet_AppointmentSPN_PartnerOrderHeaders poh
left join tagnet_AppointmentSPN_orders orders on poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN tagnet_SPNQuoting_OrderQuoteLog ql on ql.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
left join tagnet_AppointmentSPN_Partners partners on poh.PartnerID = partners.PartnerID
left join [tagnet_PAPI_Auto_Quote_Log] papi on orders.PartnerPrimaryOrderID = papi.PartnerPrimaryOrderID
OUTER APPLY (SELECT MAX(DLActualArrive) PODDate FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
AND jobtype = 'delivery') pod

 
WHERE  pod.PODDate >>= <[Parameters].[Parameter 1]>
AND pod.poddate <<= <[Parameters].[Parameter 2]>
and orders.PartnerID in ('40', '335', '435', '439')
and orders.JobType = 'delivery'

