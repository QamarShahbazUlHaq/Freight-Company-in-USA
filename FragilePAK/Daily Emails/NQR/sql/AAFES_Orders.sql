SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

select *
from 
(
	SELECT Partners.PartnerName
		,Headers.ShipperName
		,CASE 
			WHEN Ref.Reference IS NULL
				THEN Headers.ShipperName
			ELSE Ref.Reference
			END [Customer]
		,Orders.PartnerPrimaryOrderID
		,ld.Zipcode
		,ul.zipcode as UL_Zipcode
		,UL.STATE
		,Headers.DateAdded
		,ISNULL(onbscan.onb, MAX(VP.puActualArrive)) AS [Onboard]
		,MAX(ConfirmedDL.lastdl) AS [Delivered]
		,CASE 
			WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0
				THEN 'TRUE'
			ELSE 'FALSE'
			END AS [Return]
		,CASE 
			WHEN COUNT(ld.ServiceProviderID) > 0
				THEN 'TRUE'
			ELSE 'FALSE'
			END AS [Final Mile?]
	FROM dbo.tagnet_appointmentSPN_Orders AS Orders
	INNER JOIN dbo.tagnet_AppointmentSPN_Partners AS Partners ON Partners.PartnerID = Orders.PartnerID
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
			,MAX(DLActualArrive) lastdl
		FROM dbo.tagnet_appointmentSPN_Orders
		WHERE Jobtype = 'delivery'
			AND Orderstatus != 'Canceled/Ignore'
			AND Orderstatus IN (
				'Delivered and Approved'
				,'Confirmed Returned'
				,'Confirmed Destroyed'
				,'Orginal Return'
				,'LINEHAUL_RETURN'
				)
		GROUP BY PartnerPrimaryOrderID
		) AS ConfirmedDL ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT PartnerPrimaryOrderID
			,DLActualArrive
			,DLZipcode
			,OrderStatus
		FROM dbo.tagnet_appointmentSPN_Orders
		WHERE Jobtype = 'delivery'
			AND Orderstatus != 'Canceled/Ignore'
		) AS DLstate ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT b.PartnerPrimaryOrderID
			,MIN(a.MovementDate) onb
		FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
		INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
		WHERE a.movementcode IN (
				'SetOnboardScan'
				,'SetTruckLoad'
				,'SetTruckUnload'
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
			,origin.Address1
		FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
		LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = LEFT(origin.Name, 5)
		WHERE Addresstype = 'LD'
		) AS LD ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT partnerprimaryorderid
			,AddressType
			,Name
			,City
			,STATE
			,Zipcode
		FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
		WHERE Addresstype = 'UL'
		) AS UL ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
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
	WHERE OrderState NOT IN (
			10
			,50
			,82
			)
	and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')
		AND Dateadded >= DATEADD(DAY, - 100, GETDATE())
		--Aafes
		AND orders.partnerid IN (1378,1380,1382,263)
	GROUP BY Partners.PartnerName
		,Headers.ShipperName
		,ld.Zipcode
		,ul.zipcode
		,UL.STATE
		,Ref.Reference
		,Orders.PartnerPrimaryOrderID
		,Orders.PartnerID
		,Headers.DateAdded
		,onbscan.onb
		,ConfirmedDL.lastdl
) X
where   [Onboard] BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 10, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3)))) 
OR     [Delivered] BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 10, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
OR     DateAdded BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 10, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
ORDER BY DateAdded DESC
