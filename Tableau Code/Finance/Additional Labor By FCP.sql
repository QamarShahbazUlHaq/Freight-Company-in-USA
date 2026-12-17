-- Custom SQL extracted from Tableau workbook: Additional Labor By FCP
-- Project: Finance   Workbook ID: d661f105-e791-4725-9ec8-934545d15f19
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT PartnerPrimaryOrderID, AccessorialInternalNote
, tao.EventResourceDate, tao.DriverUsername, tao.ServiceProviderID, sum(occ.AccessorialCostAmount) aca
 FROM tagnet_AppointmentSPN_OrderAccessorials occ 
INNER JOIN tagnet_AppointmentDispatchSPN_OrderInfo tao on tao.JobRecID = occ.JobRecID
WHERE occ.AccessorialCode = 'Additional Labor'
AND occ.CreatedDate >>= <[Parameters].[Parameter 1]>
and occ.createddate << <[Parameters].[Parameter 2]> 
 AND tao.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)


group by
PartnerPrimaryOrderID, AccessorialInternalNote
, tao.EventResourceDate, tao.DriverUsername, tao.ServiceProviderID

having sum(occ.AccessorialCostAmount) >> 0

