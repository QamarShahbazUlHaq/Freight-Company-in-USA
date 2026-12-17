SELECT c.JobControlNumber
	,a.EventDate AS EventDate
	,c.partnerID
FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b ON a.[ResourceID] = b.[ResourceID]
INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] c ON b.JobRecID = c.JobRecID
WHERE a.[EventDate] > GETDATE() - 200
	--where a.[EventDate] > getdate()-1200
	AND c.JobType IN (
		'DELIVERY'
		,'PICKUP'
		)
	--AND c.partnerID = '2'
	AND c.OrderState NOT IN (
		10
		,50
		,82
		)
	AND c.PartnerID NOT IN (
		3
		,999
		,99
		,9263
		)
GROUP BY c.JobControlNumber
	,a.EventDate
	,c.partnerID
