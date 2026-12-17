-- Custom SQL extracted from Tableau workbook: Open Orders (14 Day Internal)
-- Project: KPIs   Workbook ID: 4a504b94-ea2e-4bf3-aa8c-b18865b3232b
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: tagnet_Parker_OpenOrders (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
	--ord.JobControlNumber,
	ord.PartnerPrimaryOrderID,
	par.PartnerName,
	ISNULL(mpar.MasterPartnerName, par.PartnerName) MasterPartner,
	poh.dateadded,
	onbscan.onb [FirstScan],
	sch.sch [ScheduledDeliveryDate],
	lsc.lsc LastScan,
	lsc.lscl LastLocation,
	os.os [OrderStatus],
	fcp.fcp,
	
	poh.ShipperName [Origin Name],
	ld.city [Origin City],
	ld.state [Origin State],
	ld.zipcode [Origin Zip],
	ul.city [Dest City],
	ul.state [Dest State],
	ul.zipcode [Dest Zip]--,
	--dbo.Parker_GetWeekDayDiff(onbscan.onb, CAST(GETDATE() as date)) [DaysSinceFirstScan]

FROM dbo.tagnet_appointmentSPN_orders ord

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh
	ON poh.partnerprimaryorderid = ord.PartnerPrimaryOrderID
	AND poh.PartnerID = ord.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par
	ON par.partnerid = ord.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerID2MasterPartner mpar
	ON mpar.partnerid = ord.PartnerID

CROSS APPLY (SELECT TOP 1 a.MovementDate onb
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
	INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
	WHERE b.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	AND a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
	AND MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
	GROUP BY a.MovementDate
	ORDER BY a.MovementDate
	) onbscan

OUTER APPLY (SELECT TOP 1 a.MovementDate lsc, a.MovementFacilityId lscl
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
	INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
	WHERE b.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	AND a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
	--AND MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
	ORDER BY a.MovementDate DESC
	) lsc

OUTER APPLY( SELECT TOP 1 sp.ServiceProviderID fcp
	FROM dbo.tagnet_appointmentSPN_Orders sp
	WHERE sp.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	AND sp.PartnerID = ord.PartnerID
	AND sp.JobType = 'Delivery'
	AND sp.ServiceProviderID NOT IN (
		(SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
		WHERE ISNULL(MasterSPCode, '' ) <<>> ''))
	ORDER BY sp.CreatedDate DESC
	) fcp

OUTER APPLY( SELECT TOP 1 os.orderstatus os
	FROM dbo.tagnet_appointmentSPN_Orders os
	WHERE os.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	AND os.PartnerID = ord.PartnerID
	AND os.OrderState NOT IN(
							10,  --'Canceled Delivery'
							26,  --'Completed (NO POD)'
							82,  --'Ignore Child'
							50,  --'Stop Automation / Ignore'
							116,  --'Claim Allocated to Provider'
							117,  --'Claim Denied'
							68,  --'Claim Property Damage'
							69,  --'Claim Property Damage Resolved'
							115,  --'Claim Rec’d'
							16,  --'Claims'
							70,  --'Claims Resolved'
							79,  --'Pending Claims'
							73,  --'To Be Disposed'
							62 --Ghost Order
						)
	ORDER BY (CASE 
				WHEN os.JobType = 'Delivery' THEN 1
				WHEN os.JobType = 'line_haul' THEN 2
				ELSE 3 END
			)
	) os

OUTER APPLY (SELECT TOP 1 AddressType, Name, City, State, Zipcode
				FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints ld
				WHERE Addresstype = 'LD'
				and ord.PartnerPrimaryOrderID = ld.PartnerPrimaryOrderID
				and ord.PartnerID = ld.PartnerID
			) ld

OUTER APPLY (SELECT TOP 1 AddressType, Name, City, State, Zipcode
				FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints ul
				WHERE Addresstype = 'UL'
				and ord.PartnerPrimaryOrderID = ul.PartnerPrimaryOrderID
				and ord.PartnerID = ul.PartnerID
			) ul

OUTER APPLY (SELECT TOP 1 dr.EventDate sch
	FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
	dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
	dbo.tagnet_appointmentSPN_Orders ord2
	WHERE dr.ResourceID = jr.ResourceID
	AND ord2.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	AND ord2.JobRecID =jr.JobRecID
	ORDER BY dr.EventDate DESC
	) sch

WHERE (ord.BillingStatusCode != 'I' or ord.BillingStatusCode IS NULL)
	AND ord.DLActualArrive is null
	AND ord.PartnerID NOT IN(999,9,3,9263)
	AND ord.OrderState NOT IN(
							10,  --'Canceled Delivery'
							26,  --'Completed (NO POD)'
							82,  --'Ignore Child'
							50,  --'Stop Automation / Ignore'
							116,  --'Claim Allocated to Provider'
							117,  --'Claim Denied'
							68,  --'Claim Property Damage'
							69,  --'Claim Property Damage Resolved'
							115,  --'Claim Rec’d'
							16,  --'Claims'
							70,  --'Claims Resolved'
							79,  --'Pending Claims'
							73,  --'To Be Disposed'
							62 --Ghost Order
						)

	--AND onbscan.onb <<=  CAST(GETDATE() -   ---CAST(dbo.AddBusinessDays(CAST(GETDATE() as date), (14 * -1) + 1) as date)
	AND ord.PartnerPrimaryOrderID NOT IN (
				SELECT c.PartnerPrimaryOrderID FROM dbo.tagnet_appointmentSPN_orders c
				WHERE c.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
				AND c.PartnerID = ord.PartnerID
				AND c.Jobtype IN('Delivery', 'Return')
				AND c.DLActualArrive is not null
				AND OrderState IN(
							5,  --'Delivered and Approved'
							7,  --'Disposal Resolved'
							66,  --'Original Returned'
							9 --Confirmed Returned
						)
					)
	--AND ord.PartnerPrimaryOrderID = '171U432175'
GROUP BY ord.PartnerPrimaryOrderID,
	par.PartnerName,
	mpar.MasterPartnerName,
	poh.dateadded,
	onbscan.onb,
	os.os,
	fcp.fcp,
	lsc.lsc,
	lsc.lscl,
	poh.ShipperName,
	ld.city,
	ld.state,
	ld.zipcode,
	ul.city,
	ul.state,
	ul.zipcode,
	sch.sch

--UNION ALL SELECT NULL,'  ALL','  ALL',NULL,NULL,NULL,NULL,NULL,'  All',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL--,NULL

