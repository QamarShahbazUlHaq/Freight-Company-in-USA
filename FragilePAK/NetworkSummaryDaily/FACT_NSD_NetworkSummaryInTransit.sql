WITH Orders_CTE
AS (
	SELECT *
	FROM tagnet_AppointmentSPN_Orders
	WHERE CreatedDate >= '2025-01-01'
	)
	,Headers_CTE
AS (
	SELECT *
	FROM tagnet_AppointmentSPN_PartnerOrderHeaders
	WHERE DateAdded >= '2025-01-01'
		AND PartnerID NOT IN (
			3
			,999
			,9263
			)
		AND PartnerPrimaryOrderID <> '902SEANTEST'
	)
SELECT CONVERT(VARCHAR(10), GETDATE(), 120) as SnapshotDate
	,delivery.OrderStatus
	,count( distinct headers.partnerprimaryorderid) AS 'PRO#'
FROM Headers_CTE headers
CROSS APPLY (
	SELECT TOP 1 *
	FROM Orders_CTE delivery
	WHERE delivery.partnerprimaryorderid = headers.partnerprimaryorderid
		AND ISNULL(BillingStatusCode, '') = ''
		AND delivery.PartnerID = headers.PartnerID
		AND delivery.jobtype = 'DELIVERY'
		--   AND delivery.DLActualArrive IS NULL
		AND delivery.orderstate NOT IN (
			10
			,50
			,82
			,5
			)
	ORDER BY DELIVERY.CREATEDDATE DESC
	) DELIVERY
CROSS APPLY (
	SELECT TOP 1 *
	FROM Orders_CTE vp
	WHERE vp.partnerprimaryorderid = headers.partnerprimaryorderid
		AND vp.jobtype IN (
			'VENDOR_PICKUP'
			,'PICKUP'
			)
	) vp
CROSS APPLY (
	SELECT TOP 1 *
	FROM tagnet_AppointmentSPN_OrderMovementEvents ome
	WHERE ome.JobRecID IN (
			SELECT JobRecID
			FROM Orders_CTE
			WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
			)
	ORDER BY MovementDate DESC
	) ome
WHERE (
		ISNULL(BillingSubmissionDate, '') = ''
		OR ISNULL(DELIVERY.BillingStatusCode, '') = ''
		)
 group by delivery.OrderStatus
 order by 1,2