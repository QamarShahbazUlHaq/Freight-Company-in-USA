-- SQL_OPTIMIZED version of sql/Cornerstone_NQR.sql: adds the index on #Notes that this script was missing
-- (the other NQR scripts already create it). Query logic is unchanged.
-- SqlQueriesCurrentlyRunning
DROP TABLE

IF EXISTS #Orders
	DROP TABLE

IF EXISTS #Notes
	SELECT *
	INTO #Orders
	FROM tagnet_AppointmentSPN_Orders orders
	WHERE 1 = 1
		AND orders.orderstate IN (5)
		AND orders.PartnerID IN (
			'341'
			,'343'
			,'339'
			,'304'
			,'811'
			,'1252'
			,'1254'
			)
		AND orders.dlactualarrive BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 8, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
		AND orders.ServiceLevel NOT IN (
			'Will Call'
			,'Return'
			,'Handling Fee'
			,'Swap Out','3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG'
			)

SELECT ton.*
INTO #Notes
FROM tagnet_AppointmentSPN_OrderNotes ton
INNER JOIN #Orders o ON o.PartnerID = ton.PartnerID
	AND o.PartnerPrimaryOrderID = ton.PartnerPrimaryOrderID

--- Indexes here:
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

-- ===== OPTIMIZED: missing index on #Notes added (main query unchanged) =====
CREATE NONCLUSTERED INDEX IX_Notes_Lookup ON #Notes (PartnerPrimaryOrderID, NoteCode) INCLUDE (NoteDate, UserName, Note, PartnerID);
SELECT partners.Partnername [Customer Name]
	,
	--orders.partnerprimaryorderid [PRO Number], 
	isnull(dbo.fn_get_override_pro(orders.PartnerID, orders.PartnerPrimaryOrderID), orders.PartnerPrimaryOrderID) AS [PRO Number]
	,headers.Reference1
	,headers.Reference2
	,orders.ServiceLevel [Service Level]
	,orders.serviceproviderID [Service Provider]
	,headers.shippername [Shipper]
	,CASE 
		WHEN Ref.Reference IS NULL
			THEN Headers.ShipperName
		ELSE Ref.Reference
		END [Customer]
	,orders.dlname [Consignee]
	,orders.OrderStatus [Order Status]
	,CASE 
		WHEN MIN(vp.PUZipcode) IS NULL
			THEN MIN(ld.Zipcode)
		ELSE MIN(vp.PUZipcode)
		END [Pickup zip]
	,orders.PUZipcode [Service Provider Zip]
	,orders.DLZipcode [Deliver Zip]
	,ul.STATE [Unload State]
	,(
		SELECT Zone
		FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
		WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
			AND GeoZ.Origin_Zipcode = orders.PUZipcode
			AND GeoZ.PartnerID = '2'
		) [Zone]
	,Headers.DateAdded
	,MIN(vp.PUActualArrive) [Pickup]
	,CASE 
		WHEN MIN(vp.dlactualarrive) IS NULL
			THEN MIN(lh.PUActualArrive)
		ELSE MIN(vp.dlactualarrive)
		END [Onboard]
	,MIN(lh.PUactualarrive) [FirstLineHaul Depart]
	,MAX(lh.dlactualarrive) [LastLineHaul Arrive]
	,isnull(MAX(re.notedate), max((lh.dlactualarrive))) [RE Date]
	,MIN(contact1.notedate) [1st Contact]
	,MIN(call1.notedate) [Last Contact]
	,MIN(SO.notedate) [Scheduled Online]
	,(
		SELECT MIN(LogDate)
		FROM tagnet_AppointmentSPN_AuditLog AL
		WHERE orders.JobRecID = AL.JobRecID
			AND LogText LIKE '%to Delivery Date Scheduled%'
			AND LogCode = 'save'
		) [Scheduled Manually]
	,(
		SELECT MAX(DR.EventDate)
		FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
			,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
			,#Orders ord
		WHERE dr.ResourceID = jr.ResourceID
			AND ord.JobRecID = jr.JobRecID
			AND ord.partnerprimaryOrderID = orders.partnerprimaryOrderId
		) [Scheduled For]
	,
	--FORMAT(ISNULL(ScheduledFor.OverrideWindowStart,ScheduledFor.StartTime), 'hh:mm tt') [TimeWindowStart],
	--FORMAT(ISNULL(ScheduledFor.OverrideWindowEnd,ScheduledFor.EndTime), 'hh:mm tt') [TimeWindowEnd],
	CAST(ISNULL(ScheduledFor.OverrideWindowStart, ScheduledFor.StartTime) AS TIME(0)) [TimeWindowStart]
	,CAST(ISNULL(ScheduledFor.OverrideWindowEnd, ScheduledFor.EndTime) AS TIME(0)) [TimeWindowEnd]
	,fa.note [First Availble (FA)]
	,fod.note [First Availble (CP)]
	,MAX(orders.DLActualDepart) [Delivered]
	,(
		SELECT CASE 
				WHEN COUNT(notecode) <= 1
					THEN 1
				ELSE COUNT(notecode)
				END
		FROM #Notes notes
		WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
			AND notecode IN (
				'1C'
				,'2C'
				,'3C'
				,'MC'
				,'SI'
				,'SO'
				,'1T'
				,'2T'
				,'3T'
				,'MT'
				,'1F'
				,'2F'
				,'3F'
				,'MF'
				)
		) [Total Contacts]
	,
	--exception notes count columns
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'AC'
				) > 0
			THEN 1
		ELSE 0
		END [AC]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'BP'
				) > 0
			THEN 1
		ELSE 0
		END [BP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CC'
				) > 0
			THEN 1
		ELSE 0
		END [CC]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CI'
				) > 0
			THEN 1
		ELSE 0
		END [CI]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CP'
				) > 0
			THEN 1
		ELSE 0
		END [CP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DA'
				) > 0
			THEN 1
		ELSE 0
		END [DA]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DF'
				) > 0
			THEN 1
		ELSE 0
		END [DF]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DR'
				) > 0
			THEN 1
		ELSE 0
		END [DR]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DS'
				) > 0
			THEN 1
		ELSE 0
		END [DS]
	,
	--CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'NR') > 0 THEN 1 ELSE 0 END [NR],
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'OH'
				) > 0
			THEN 1
		ELSE 0
		END [OH]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'OS'
				) > 0
			THEN 1
		ELSE 0
		END [OS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'QP'
				) > 0
			THEN 1
		ELSE 0
		END [QP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'RA'
				) > 0
			THEN 1
		ELSE 0
		END [RA]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'SR'
				) > 0
			THEN 1
		ELSE 0
		END [SR]
	,
	--CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'SS') > 0 THEN 1 ELSE 0 END [SS],
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'ST'
				) > 0
			THEN 1
		ELSE 0
		END [ST]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'TB'
				) > 0
			THEN 1
		ELSE 0
		END [TB]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'TS'
				) > 0
			THEN 1
		ELSE 0
		END [TS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'UP'
				) > 0
			THEN 1
		ELSE 0
		END [UP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'WD'
				) > 0
			THEN 1
		ELSE 0
		END [WD]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'WI'
				) > 0
			THEN 1
		ELSE 0
		END [WI]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'WS'
				) > 0
			THEN 1
		ELSE 0
		END [WS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'IS'
				) > 0
			THEN 1
		ELSE 0
		END [IS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'NC'
				) > 0
			THEN 1
		ELSE 0
		END [NC]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'MB'
				) > 0
			THEN 1
		ELSE 0
		END [MB]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'RH'
				) > 0
			THEN 1
		ELSE 0
		END [RH]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CR'
				) > 0
			THEN 1
		ELSE 0
		END [CR]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'LS'
				) > 0
			THEN 1
		ELSE 0
		END [LS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM #Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DW'
				) > 0
			THEN 1
		ELSE 0
		END [DW]
	,
	/*CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'X?') > 0 THEN 1 ELSE 0 END [X?],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XA') > 0 THEN 1 ELSE 0 END [XA],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XD') > 0 THEN 1 ELSE 0 END [XD],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XO') > 0 THEN 1 ELSE 0 END [XO],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XQ') > 0 THEN 1 ELSE 0 END [XQ],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XR') > 0 THEN 1 ELSE 0 END [XR],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XS') > 0 THEN 1 ELSE 0 END [XS],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XT') > 0 THEN 1 ELSE 0 END [XT],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XU') > 0 THEN 1 ELSE 0 END [XU],
CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XZ') > 0 THEN 1 ELSE 0 END [XZ],
--eDemand Survey response columns*/
	--CASE WHEN (SELECT COUNT(notecode) FROM #Notes   notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WA') > 0 THEN 1 ELSE 0 END [WA],
	ISNULL(Q1.Answer, Q1_b.Answer) [Q1]
	,ISNULL(Q2.Answer, Q2_b.Answer) [Q2]
	,ISNULL(Q3.Answer, Q3_b.Answer) [Q3]
	,ISNULL(Q4.Answer, Q4_b.Answer) [Q4]
	,ISNULL(Q5.Answer, Q5_b.Answer) [Q5]
	,ISNULL(Q6.Answer, Q6_b.Answer) [Q6]
	,ISNULL(Q7.Answer, Q7_b.Answer) [Q7]
	,
	-- idp.JobRecID [IDP Job Rec ID],
	substring(mi.note, 1, (len(mi.note) - 3)) AS miles
	,MAX(cast(orders.DLActualArrive AS TIME(0))) [DLActualArriveTime]
	,MAX(cast(orders.DLActualDepart AS TIME(0))) [DLActualDepartTime]
--left(origin.DLName,5) as OriginSP
/*STUFF((SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
WHERE sk.PartnerPrimaryOrderID = orders.partnerprimaryorderid
FOR xml PATH ('')), 1, 1, '') Skus*/
/*CASE
WHEN OrderHeaders.OnboardScanDate IS NULL AND MIN(vp.dlactualarrive) IS NULL
THEN 0
WHEN max(re.NoteDate) IS NULL
THEN dbo.Parker_GetWeekDayDiff(ISNULL(OrderHeaders.OnboardScanDate, MIN(vp.dlactualarrive)), OrderHeaders.DeliveryDate)
ELSE dbo.Parker_GetWeekDayDiff(ISNULL(OrderHeaders.OnboardScanDate, MIN(vp.dlactualarrive)), OrderHeaders.REDate)
END [LinehaulTransit]*/
--@DateFrom = '2020-01-01 00:00:00.000', @DateTo = '2020-01-07 00:00:00.000')
-- MIN(vp.dlactualarrive), max(re.NoteDate)) as [SP Transit]
FROM #Orders orders
OUTER APPLY (
	SELECT TOP 1 *
	FROM #Orders idp
	WHERE idp.PartnerID = orders.PartnerID
		AND idp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		AND idp.JobRecID <> orders.JobRecID
		AND idp.JobType = orders.JobType
	) idp
INNER JOIN dbo.tagnet_appointmentSPN_partners partners ON orders.partnerid = partners.partnerid
OUTER APPLY (
	SELECT TOP 1 substring(ordn.note, 23, 11) note
	FROM #Notes ordn
	WHERE ordn.partnerid = orders.PartnerID
		AND ordn.partnerprimaryorderId = orders.partnerprimaryorderID
		AND username IN ('TAGNET')
		AND ordn.notecode = 'FA'
	--and 
	ORDER BY ordn.notedate
	) fa
OUTER APPLY (
	SELECT TOP 1 substring(n.note, 72, 11) note
	FROM #Notes n
	WHERE ORDERS.PartnerID = N.PartnerID
		AND orders.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
		AND notecode = 'CP'
		AND username IN (
			'SCHEDULING'
			,'RDY2SCH'
			)
		AND EXISTS (
			SELECT notecode
			FROM #Notes note
			WHERE note.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
				AND notecode = 'SO'
			)
	) fod
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,ReferenceType
		,Reference
	FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
	WHERE ReferenceType = 'TG'
	) AS Ref ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID
INNER JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers ON orders.partnerprimaryorderid = headers.partnerprimaryorderid
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,puzipcode
		,dlactualarrive
		,PUActualArrive
	FROM tagnet_AppointmentSPN_Orders
	WHERE jobtype = 'vendor_pickup'
		AND OrderState NOT IN (
			10
			,50
			,82
			)
	) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,zipcode
		,STATE
	FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
	WHERE addresstype = 'ul'
	) ul ON ul.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,puzipcode
		,PUActualArrive
		,DLActualArrive
	FROM tagnet_AppointmentSPN_Orders
	WHERE jobtype = 'linehaul'
	) lh ON lh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM #Notes
	WHERE Notecode = 'RE'
	) re ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM #Notes
	WHERE Notecode = '1C'
	) AS call1 ON call1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM #Notes
	WHERE Notecode IN (
			'1C'
			,'2C'
			,'3C'
			,'MC'
			,'SI'
			,'SO'
			,'1T'
			,'2T'
			,'3T'
			,'MT'
			,'1F'
			,'2F'
			,'3F'
			,'MF'
			)
	) AS contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM #Notes
	WHERE Notecode = 'SO'
	) AS SO ON SO.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
	FROM tagnet_AppointmentSPN_Orders
	WHERE OrderState = '17'
	) reconsign ON reconsign.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE '%Was the delivery team prompt and courteous?%'
	) Q1 ON Orders.JobRecID = Q1.JobRecID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE '%Was your merchandise received in good condition?%'
	) Q2 ON Orders.JobRecID = Q2.JobRecID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE '%Are you missing any portion of your order?%'
	) Q3 ON Orders.JobRecID = Q3.JobRecID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE '%Was there any damage to the external package of your delivery?%'
	) Q4 ON Orders.JobRecID = Q4.JobRecID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE 'Was there any damage to your residence caused by the delivery team?'
	) Q5 ON Orders.JobRecID = Q5.JobRecID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE '%Did you recieve a call ahead prior to delivery?%'
	) Q6 ON Orders.JobRecID = Q6.JobRecID
LEFT JOIN (
	SELECT jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE Question LIKE 'Additional comments and concerns for your order:'
	) Q7 ON Orders.JobRecID = Q7.JobRecID
----
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE '%Was the delivery team prompt and courteous?%'
	) Q1_b
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE '%Was your merchandise received in good condition?%'
	) Q2_b
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE '%Are you missing any portion of your order?%'
	) Q3_b
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE '%Was there any damage to the external package of your delivery?%'
	) Q4_b
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE 'Was there any damage to your residence caused by the delivery team?'
	) Q5_b
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE '%Did you recieve a call ahead prior to delivery?%'
	) Q6_b
OUTER APPLY (
	SELECT TOP 1 jobrecid
		,questionnumber
		,Answer
	FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
	WHERE idp.JobRecID = JobRecID
		AND Question LIKE 'Additional comments and concerns for your order:'
	) Q7_b
---
OUTER APPLY (
	SELECT TOP 1 pon.partnerprimaryorderid
		,pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE notecode = 'Distance'
		AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
	) mi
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
OUTER APPLY (
	SELECT TOP 1 DR.EventDate
		,jr.OverrideWindowStart
		,jr.OverrideWindowEnd
		,ew.StartTime
		,ew.EndTime
	FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
		,tagnet_AppointmentDispatchSPN_EventWindows ew
		,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
	JOIN #Orders Orders2 ON Orders2.JobRecID = jr.JobRecID
	WHERE 1 = 1
		AND dr.ResourceID = jr.ResourceID
		AND orders2.JobRecID = jr.JobRecID
		AND ew.EventWindowID = dr.EventWindowID
		AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID --
		AND orders2.jobtype = 'Delivery'
	ORDER BY DR.EventDate DESC
	) ScheduledFor
OUTER APPLY (
	SELECT (
			stuff((
					SELECT DISTINCT ', ' + ome.Reference
					FROM tagnet_AppointmentSPN_PartnerOrderAdditionalReferences ome
					WHERE ReferenceType = 'Tracking'
						AND ome.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
					FOR XML PATH('')
					), 1, 1, '')
			) AS Customtracking
	) ct
WHERE orders.ServiceProviderID NOT IN (
		SELECT ServiceProviderID
		FROM tagnet_AppointmentSPN_ServiceProviders
		WHERE ISNULL(MasterSPCode, '') <> ''
		)
GROUP BY partners.Partnername
	,headers.Reference1
	,headers.Reference2
	,orders.partnerprimaryorderid
	,orders.ServiceLevel
	,orders.serviceproviderID
	,headers.shippername
	,Ref.Reference
	,orders.dlname
	,orders.OrderStatus
	,vp.PUZipcode
	,orders.PUZipcode
	,orders.DLZipcode
	,ScheduledFor.OverrideWindowStart
	,ScheduledFor.StartTime
	,ul.STATE
	,Headers.DateAdded
	,orders.JobRecID
	,mi.note
	,ScheduledFor.OverrideWindowEnd
	,ScheduledFor.EndTime
	,orders.PartnerID
	,ScheduledFor.eventdate
	,Q1.Answer
	,Q2.Answer
	,Q3.Answer
	,Q4.Answer
	,Q5.Answer
	,Q6.Answer
	,Q7.Answer
	,Q1_b.Answer
	,Q2_b.Answer
	,Q3_b.Answer
	,Q4_b.Answer
	,Q5_b.Answer
	,Q6_b.Answer
	,Q7_b.Answer
	,fa.note
	,fod.note
--origin.DLName
--notes.NoteCode
ORDER BY orders.PartnerPrimaryOrderID
