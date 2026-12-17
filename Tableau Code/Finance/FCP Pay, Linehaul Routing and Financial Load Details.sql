-- Custom SQL extracted from Tableau workbook: FCP Pay, Linehaul Routing and Financial Load Details
-- Project: Finance   Workbook ID: aa4fedea-b4e0-4082-ad04-e0b10a73229d
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: tagnet_SPNReporting_LoadDetailsReport_Financial (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT chart.ServiceProviderID, pay.PayChart, pay.ServiceLevel
, pay.StartRange_Weight, pay.EndRange_Weight, pay.StartRange_Distance, pay.EndRange_Distance
, pay.[Value], pay.FlatAddOn, pay.IsMultiplier, pay.CreatedDate
  FROM [tagnet].[dbo].[tagnet_SPNRating_Pay_SP2Chart] chart
  INNER JOIN [tagnet].[dbo].[tagnet_SPNRating_Pay] pay on chart.PayChart = pay.PayChart

