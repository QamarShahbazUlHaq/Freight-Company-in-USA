-- Custom SQL extracted from Tableau workbook: Load Scan Percentages
-- Project: KPIs   Workbook ID: 8fd4a91d-ed26-4f11-a7e4-f9681a0e5c84
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT --TOP 10 tracking.* ,
orders.PartnerPrimaryOrderID,
orders.partnerid,
tracking.LoadID,
tracking.MasterLoadID,
tracking.Origin,
tracking.Destination,
fcp.fcp FinalDest,
ISNULL(pfi.qonb,0) Qonboarded,
ISNULL(scans.LdItems, 0) LdItems,
ISNULL(scans.UlItems,0) UlItems,
ISNULL(scans.OnbItems, 0) OnbItems,
tracking.EstimatedLoadDate,
tracking.ActualLoadDate,
tracking.EstimatedUnloadDate,
tracking.ActualUnloadDate,
g.NoteCode [GO]

FROM  dbo.tagnet_AppointmentSPN_LoadTracking tracking

LEFT JOIN dbo.tagnet_AppointmentSPN_Orders orders on orders.PartnerReference2 = tracking.LoadID

OUTER APPLY (SELECT SUM(CASE WHEN ome.MovementCode = 'SetTruckLoad' THEN 1 ELSE 0 END) LdItems,
		SUM(CASE WHEN ome.MovementCode = 'SetTruckUnLoad' THEN 1 ELSE 0 END) UlItems,
		SUM(CASE WHEN ome.MovementCode = 'SetOnboardScan' THEN 1 ELSE 0 END) OnbItems
		FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome 
		WHERE ome.JobRecID = orders.JobRecID
		AND ome.MovementCode IN ('SetTruckLoad', 'SetOnboardScan', 'SetTruckUnLoad')
	) scans

OUTER APPLY( SELECT TOP 1 sp.ServiceProviderID fcp
		FROM dbo.tagnet_appointmentSPN_Orders sp
		WHERE sp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		AND sp.PartnerID = orders.PartnerID
		AND sp.JobType = 'Delivery'
		AND sp.ServiceProviderID NOT IN (
			(SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
			WHERE ISNULL(MasterSPCode, '' ) <<>> ''))
		ORDER BY sp.CreatedDate DESC
	) fcp

OUTER APPLY(SELECT SUM(pfi.quantityonboarded) qonb
		FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
		WHERE pfi.PartnerID = orders.PartnerID
		AND pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	) pfi

OUTER APPLY (SELECT TOP 1 g.NoteCode
		FROM dbo.tagnet_AppointmentSPN_OrderNotes g
		WHERE g.PartnerID = orders.PartnerID
		AND g.PartnerPrimaryOrderID	= orders.PartnerPrimaryOrderID
		AND tracking.LoadID = g.Note
		AND g.NoteCode = 'GO'
	) g


WHERE --tracking.LoadID = 'T210804-00003'
CAST(tracking.actualunloaddate as date) >>= <[Parameters].[Parameter 1]>
AND CAST(tracking.actualunloaddate as date)  << <[Parameters].[Parameter 2]> + 1
AND orders.orderstate  NOT IN (10,50,82)
AND orders.PartnerID not IN('1','3','999', '9263')
--AND orders.partnerprimaryorderid = '213U59674'

UNION ALL SELECT 'ALL',999,'ALL','ALL','ALL','ALL','ALL',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL

