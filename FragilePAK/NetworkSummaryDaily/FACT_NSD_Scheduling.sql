SELECT CAST(aspn.AuditDate AS DATE) [Date]
	,COUNT(ord.partnerprimaryorderid) [Orders]
	,SUM(CASE 
			WHEN SO.NoteCode IS NULL
				THEN 0
			ELSE 1
			END) [SO]
	,SUM(CASE 
			WHEN MSch.JobRecID IS NULL
				THEN 0
			ELSE 1
			END) [MSch]
	,SUM(CASE 
			WHEN SO.NoteCode IS NOT NULL
				AND MSch.JobRecID IS NOT NULL
				THEN 1
			ELSE 0
			END) [SO & MSch]
FROM audit.SPNOrders aspn
INNER JOIN dbo.tagnet_appointmentSPN_Orders ord ON ord.JobRecID = aspn.jobrecid
OUTER APPLY (
	SELECT TOP 1 ordn.NoteCode
	FROM dbo.tagnet_AppointmentSPN_OrderNotes ordn
	WHERE ordn.NoteCode = 'SO'
		--AND ordn.NoteDate  >= CAST(GETDATE()-120 as date) 
		AND ordn.NoteDate >= CAST(GETDATE() - 90 AS DATE)
		AND ord.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID
		AND CAST(aspn.AuditDate AS DATE) = CAST(ordn.NoteDate AS DATE)
	) SO
OUTER APPLY (
	SELECT TOP 1 al.JobRecID
	FROM tagnet_AppointmentSPN_AuditLog al
	WHERE al.LogText LIKE '%to Delivery Date Scheduled%'
		AND al.LogDate >= CAST(GETDATE() - 90 AS DATE)
		AND al.LogCode = 'save'
		AND ord.JobRecID = al.JobRecID
		AND CAST(al.LogDate AS DATE) = CAST(aspn.AuditDate AS DATE)
	) MSch
WHERE NewOrderStateId = 3
	AND CAST(aspn.AuditDate AS DATE) >= CAST(GETDATE() - 90 AS DATE)
--AND CAST(aspn.AuditDate as date)  >= CAST(GETDATE()-200 as date)
GROUP BY CAST(aspn.AuditDate AS DATE)
