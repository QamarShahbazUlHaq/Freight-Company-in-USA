-- Custom SQL extracted from Tableau workbook: Tempur Accessorial Report
-- Project: Finance   Workbook ID: c0ff5a1d-c7e2-422d-b87d-06a8c0fde704
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 
	poh.PartnerPrimaryOrderID,
	BillingSubmissionDate,
       poh.Reference2,
       Reference1,
       AccessorialCode,
       AccessorialRevenueAmount,
    AccessorialQty,
  ccm.customer_charge_code
FROM tagnet_AppointmentSPN_PartnerOrderHeaders poh
    INNER JOIN tagnet_AppointmentSPN_Orders del ON del.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
    INNER JOIN tagnet_AppointmentSPN_OrderAccessorials occ ON occ.JobRecID = del.JobRecID

LEFT JOIN [SQLSERVER02].tagnet_queue.config.charge_code_mapping ccm ON COALESCE(ccm.customer_id, 24) = 23
 AND ccm.fp_charge_code = UPPER(occ.AccessorialCode)

WHERE BillingSubmissionDate
      BETWEEN <[Parameters].[Parameter 1]> AND <[Parameters].[Parameter 2]> + 0.9999
      AND AccessorialCode NOT IN ( 'Transportation' )
      AND poh.PartnerID IN ( 733, 735, 737, 739 )
      AND AccessorialRevenueAmount >> 0

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 
	poh.PartnerPrimaryOrderID,
	BillingSubmissionDate,
       poh.Reference2,
       Reference1,
       AccessorialCode,
       AccessorialRevenueAmount,
    AccessorialQty,
  ccm.customer_charge_code
FROM tagnet_AppointmentSPN_PartnerOrderHeaders poh
    INNER JOIN tagnet_AppointmentSPN_Orders del ON del.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
    INNER JOIN tagnet_AppointmentSPN_OrderAccessorials occ ON occ.JobRecID = del.JobRecID

LEFT JOIN [SQLSERVER02].tagnet_queue.config.charge_code_mapping ccm ON COALESCE(ccm.customer_id, 24) = 23
 AND ccm.fp_charge_code = UPPER(occ.AccessorialCode)

WHERE BillingSubmissionDate
      BETWEEN <[Parameters].[Parameter 1]> AND <[Parameters].[Parameter 2]> + 0.9999
      AND AccessorialCode NOT IN ( 'Transportation' )
      AND poh.PartnerID IN ( 733, 735, 737, 739 )
      AND AccessorialRevenueAmount >> 0

