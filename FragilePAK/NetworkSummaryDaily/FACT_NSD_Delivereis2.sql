WITH CTE (
	MasterPartnerName
	,Partnername
	,ProNumber
	,[Delivery Date]
	)
AS (
	SELECT isnull(masp.MasterPartnerName, par.PartnerName) AS [MasterPartnerName]
		,par.PartnerName AS [Partnername]
		,orders.PartnerPrimaryOrderID [ProNumber]
		,isnull(cast(sysad.AD AS DATE), cast(orders2.DLActualArrive AS DATE)) [Delivery Date]
	FROM dbo.tagnet_appointmentSPN_Orders Orders
	INNER JOIN dbo.tagnet_AppointmentSPN_Partners Par ON Par.PartnerID = Orders.PartnerID
	LEFT JOIN dbo.tagnet_AppointmentSPN_partnerid2masterpartner AS masp ON masp.PartnerID = orders.PartnerID
	OUTER APPLY (
		SELECT Min(AuditDate) AD
		FROM tagnet.audit.SPNOrders sysad
		JOIN dbo.tagnet_appointmentSPN_Orders ord3 ON sysad.JobRecId = ord3.JobRecID
			AND sysad.NewOrderStateId = Ord3.OrderState
		WHERE ord3.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			AND ord3.Orderstate IN (
				'5'
				,--Delivered and Approved
				'7'
				,--Disposal Resolved
				'9'
				,--Confirmed Returned
				'16'
				,--Claims
				'58'
				,--LINEHAUL_RETURN
				'62'
				,--Ghost Order
				'66'
				,--Original Returned
				'68'
				,--Claim Property Damage
				'69'
				,--Claim Property Damage Resolved
				'70'
				,--Claims Resolved
				'73'
				,--To Be Disposed
				'79'
				,--Pending Claims
				'115'
				,--Claim Rec’d
				'116'
				,--Claim Allocated to Provider
				'117'
				) --Claim Denied)
		GROUP BY ord3.PartnerPrimaryOrderID
		) sysad
	LEFT JOIN (
		SELECT ord.PartnerPrimaryOrderID
			,min(ord.DLActualArrive) AS [DLActualArrive]
		FROM dbo.tagnet_appointmentSPN_Orders Ord
		WHERE ord.Orderstate IN (
				'5'
				,--Delivered and Approved
				'7'
				,--Disposal Resolved
				'9'
				,--Confirmed Returned
				'16'
				,--Claims
				'58'
				,--LINEHAUL_RETURN
				'62'
				,--Ghost Order
				'66'
				,--Original Returned
				'68'
				,--Claim Property Damage
				'69'
				,--Claim Property Damage Resolved
				'70'
				,--Claims Resolved
				'73'
				,--To Be Disposed
				'79'
				,--Pending Claims
				'115'
				,--Claim Rec’d
				'116'
				,--Claim Allocated to Provider
				'117' --Claim Denied)
				)
		GROUP BY ord.PartnerPrimaryOrderID
		) orders2 ON orders.PartnerPrimaryOrderID = Orders2.PartnerPrimaryOrderID
	WHERE OrderState NOT IN (
			'10'
			,--Canceled Delivery
			'26'
			,--Completed (NO POD)
			'62'
			,--Ghost Order
			'82'
			) --Ignore Child) -- Delivered and Approved
		AND orders.PartnerID NOT IN (
			'999'
			,'9'
			,'3'
			,'9263'
			)
		AND isnull(sysad.AD, orders2.DLActualArrive) >= getdate() - 200
	--and isnull(sysad.AD, orders2.DLActualArrive) >= getdate()-1200
	GROUP BY Par.PartnerName
		,orders.PartnerPrimaryOrderID
		,cast(sysad.AD AS DATE)
		,masp.MasterPartnerName
		,cast(orders2.DLActualArrive AS DATE)
	)
SELECT cte.masterpartnername
	,cte.[Delivery Date]
	,count(cte.ProNumber) ProCount
FROM cte
GROUP BY cte.[Delivery Date]
	,cte.masterpartnername
