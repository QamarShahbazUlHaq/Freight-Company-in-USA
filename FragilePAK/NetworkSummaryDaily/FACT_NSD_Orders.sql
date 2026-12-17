SELECT Partners.PartnerName
	,ISNULL(pmp.MasterPartnerName, Partners.PartnerName) [MasterName]
	,CASE 
		WHEN Ref.Reference IS NULL
			THEN Headers.ShipperName
		ELSE Ref.Reference
		END [Customer]
	,Orders.PartnerPrimaryOrderID
	,cast(Headers.DateAdded AS DATE) DateAdded
	,onbscan.onb AS [Onboard]
	,MAX(ConfirmedDL.DLActualArrive) AS [Delivered]
	,CASE 
		WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0
			THEN 'TRUE'
		ELSE 'FALSE'
		END AS [Return]
	,CASE 
		WHEN COUNT(ld.ServiceProviderID) > 0
			THEN 1
		ELSE 0
		END AS [Final Mile?]
	,ord2.ServiceLevel [Service Level]
	,ref2.reference
FROM dbo.tagnet_appointmentSPN_Orders AS Orders
INNER JOIN dbo.tagnet_AppointmentSPN_Partners AS Partners ON Partners.PartnerID = Orders.PartnerID
LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerID2MasterPartner pmp ON pmp.PartnerID = orders.partnerid
LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders AS Headers ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,DLActualArrive
		,PUActualArrive
	FROM dbo.tagnet_appointmentSPN_Orders
	WHERE Jobtype = 'vendor_pickup'
		AND OrderStatus != 'Canceled/Ignore'
	) AS VP ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,ReferenceType
		,Reference
	FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
	WHERE ReferenceType = 'TG'
	) AS Ref ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,DLActualArrive
		,DLZipcode
	FROM dbo.tagnet_appointmentSPN_Orders
	WHERE Jobtype = 'delivery'
		--AND Orderstatus !='Canceled/Ignore'
		AND Orderstate IN (
			5
			,--'Delivered and Approved', 
			9
			,--'Confirmed Returned', 
			66
			,--'Orginal Return',
			58
			,--'LINEHAUL_RETURN',
			16
			,--'Claims',
			70 --'Claims Resolved',
			)
	) AS ConfirmedDL ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT b.PartnerPrimaryOrderID
		,MIN(a.MovementDate) onb
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
	INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
	WHERE a.movementcode IN (
			'SetOnboardScan'
			,'SetTruckLoad'
			,'SetTruckUnload'
			,'Inventory'
			,'Location'
			,'OutForDelivery'
			)
		AND MovementFacilityId NOT IN (
			'ASN'
			,'NC012'
			,'IL012'
			,'WA029'
			,'DDDC'
			,'WDDC'
			,'WCDC'
			,'ACKTX'
			,'CA043'
			,'CO007'
			,'LVSAC'
			,'NC011'
			,'NJ008'
			,'SCDCH'
			,'SCDCO'
			,'SCDDP'
			,'SCDDV'
			,'SCDPT'
			)
	GROUP BY b.PartnerPrimaryOrderID
	) onbscan ON onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT origin.partnerprimaryorderid
		,origin.AddressType
		,origin.Name
		,origin.City
		,origin.STATE
		,origin.Zipcode
		,spn.ServiceProviderID
	FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
	LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = LEFT(origin.Name, 5)
	WHERE Addresstype = 'LD'
	) AS LD ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,DLActualArrive
		,OrderStatus
		,servicelevel
	FROM dbo.tagnet_appointmentSPN_Orders
	WHERE ServiceLevel = 'return'
		AND Orderstate NOT IN (
			10
			,50
			,82
			)
	) AS returnservice ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT TOP 1 servicelevel
	FROM dbo.tagnet_appointmentSPN_Orders AS ord2
	WHERE headers.partnerprimaryorderid = ord2.partnerprimaryorderid
	) AS ord2
OUTER APPLY (
	SELECT TOP 1 PartnerPrimaryOrderID
		,ReferenceType
		,Reference
	FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences ref2
	WHERE ReferenceType = 'CT'
		AND Orders.PartnerPrimaryOrderID = Ref2.PartnerPrimaryOrderID
	) AS Ref2
WHERE OrderState NOT IN (
		10
		,50
		,82
		)
	AND orders.PartnerID NOT IN (
		'999'
		,'3'
		,'9263'
		,'99'
		)
	AND Dateadded > (GETDATE() - 150)
--AND Dateadded > (GETDATE()-1200)
--AND orders.ServiceLevel NOT IN('Will Call', 'Return', 'Handling Fee', 'Swap Out')
GROUP BY Partners.PartnerName
	,Headers.ShipperName
	,ld.Zipcode
	,Ref.Reference
	,Orders.PartnerPrimaryOrderID
	,Orders.PartnerID
	,Headers.DateAdded
	,onbscan.onb
	,ord2.ServiceLevel
	,pmp.MasterPartnerName
	,ref2.reference
ORDER BY Headers.DateAdded DESC
