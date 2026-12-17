-- SQL_OPTIMIZED: no change needed - identical to sql/BTX_NQR.sql (already runs in about a second on the server).
-- SqlQueriesCurrentlyRunning
DROP TABLE

IF EXISTS #Orders
	DROP TABLE

IF EXISTS #Notes
	SELECT *
	INTO #Orders
	FROM tagnet_AppointmentSPN_Orders orders
	WHERE 1 = 1
		AND orders.dlactualarrive BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 8, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
		AND orders.orderstate IN (5)
		AND orders.ServiceLevel NOT IN (
			'Will Call'
			,'Return'
			,'Handling Fee'
			,'Swap Out','3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG'
			)
		/* and orders.PartnerID not in (91017,91016,91009,91008,91007,91006,9938,9937,9930,9929,
							 9923,9922,9919,9918,9917,9916,9898,9897,9886,9885,9880,
							 9879,9860,9859,9756,9754,9753,9750,9749,9678,9668,9667,
							 9664,9663,9304,9303,1017,1016,1009,1008,1007,1006,938,
							 937,930,929,923,922,919,918,917,916,898,897,886,885,
							 880,879,860,859,853,754,753,750,749,687,668,667,664,
							 663,353,303,733,734,735,736,737,738,739,740)*/
		--BTX
		AND orders.partnerid IN (
			179
			,1098
			,1100
			,1102
			,1106
			,1108
			,1110
			,1112
			,1114
			,1116
			,1118
			,1120
			,1226
			)

--eshipping
--and orders.PartnerID in (1008, 1072)
--WWE-Sair
--and orders.PartnerID in (1128,1130)
-- Life Fitness
--and orders.PartnerID  in ( select partnerid from tagnet_AppointmentSPN_Partners where PartnerName like 'BTX-Life%')
-- Lovesac
--and orders.PartnerID  in  ( select partnerid from tagnet_AppointmentSPN_Partners where PartnerName like 'Lovesac%')
-- DM
--and orders.PartnerID  in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)
--Ghent
--and orders.PartnerID in (1142,1140)
--and orders.partnerID in (1032)
SELECT ton.*
INTO #Notes
FROM tagnet_AppointmentSPN_OrderNotes ton
INNER JOIN #Orders o ON o.PartnerID = ton.PartnerID
	AND o.PartnerPrimaryOrderID = ton.PartnerPrimaryOrderID

--- Indexes here:
CREATE NONCLUSTERED INDEX IX_Orders_Filter ON #Orders (
	PartnerID
	,dlactualarrive
	,OrderState
	) INCLUDE (
	ServiceLevel
	,PartnerPrimaryOrderID
	,JobRecID
	,JobType
	,PUZipcode
	,DLZipcode
	);

CREATE NONCLUSTERED INDEX IX_Notes_Lookup ON #Notes (
	PartnerPrimaryOrderID
	,NoteCode
	) INCLUDE (
	NoteDate
	,UserName
	,Note
	);

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

SELECT partners.Partnername [Customer Name]
	,orders.partnerprimaryorderid [PRO Number]
	,-- So Cornerstone does not have PartnerprimaryID
	headers.Reference1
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
	,ld.STATE [Load State]
	,-- Cornerstone does not have this column
	ul.STATE [Unload State]
	,(
		SELECT Zone
		FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
		WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
			AND GeoZ.Origin_Zipcode = orders.PUZipcode
			AND GeoZ.PartnerID = '2'
		) [Zone]
	,(
		SELECT TOP 1 Distance
		FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
		WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
			AND GeoZ.Origin_Zipcode = orders.PUZipcode
		) [Last Miles Distance]
	,--- Cornerstone does not have This Column
	Headers.DateAdded
	,pap.windowstart
	,-- Cornerstone does not have this Column
	MIN(vp.PUActualArrive) [Pickup]
	,onbdate.onb [Onboard]
	,-- Cornerstone logic here is different
	MIN(lh.PUactualarrive) [FirstLineHaul Depart]
	,MAX(lh.dlactualarrive) [LastLineHaul Arrive]
	,isnull(MAX(re.notedate), max((lh.dlactualarrive))) [RE Date]
	,MIN(contact1.notedate) [1st Contact]
	,MIN(call1.notedate) [First Call]
	,(
		SELECT MIN(NoteDate)
		FROM dbo.#Notes notes
		WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
			AND notecode = 'NR'
		) [NR Date]
	,MIN(SO.notedate) [Scheduled Online]
	,(
		SELECT MIN(LogDate)
		FROM tagnet_AppointmentSPN_AuditLog AL
		WHERE orders.JobRecID = AL.JobRecID
			AND LogText LIKE '%to Delivery Date Scheduled%'
			AND LogCode = 'save'
		) [Scheduled Manually]
	,
	--    FORMAT(ISNULL(ScheduledFor.OverrideWindowStart,ScheduledFor.StartTime), 'hh:mm tt') [TimeWindowStart],
	--    FORMAT(ISNULL(ScheduledFor.OverrideWindowEnd,ScheduledFor.EndTime), 'hh:mm tt') [TimeWindowEnd], 
	CAST(ISNULL(ScheduledFor.OverrideWindowStart, ScheduledFor.StartTime) AS TIME(0)) [TimeWindowStart]
	,CAST(ISNULL(ScheduledFor.OverrideWindowEnd, ScheduledFor.EndTime) AS TIME(0)) [TimeWindowEnd]
	,fa.note [First Availble (FA)]
	,fod.note [First Availble (CP)]
	,(
		SELECT MAX(DR.EventDate)
		FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
			,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
		WHERE dr.ResourceID = jr.ResourceID
			AND orders.JobRecID = jr.JobRecID
		) [Scheduled For]
	,MAX(orders.DLActualDepart) [Delivered]
	,(
		SELECT CASE 
				WHEN COUNT(notecode) <= 1
					THEN 1
				ELSE COUNT(notecode)
				END
		FROM dbo.#Notes notes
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
				,'1L'
				,'2L'
				,'3L'
				,'ML'
				,'_1'
				,'_2'
				,'_3'
				,'_4'
				,'*1'
				,'*2'
				,'*3'
				,'*4'
				)
		) [Total Contacts]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'AC'
				) > 0
			THEN 1
		ELSE 0
		END [AC]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'BP'
				) > 0
			THEN 1
		ELSE 0
		END [BP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CC'
				) > 0
			THEN 1
		ELSE 0
		END [CC]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CI'
				) > 0
			THEN 1
		ELSE 0
		END [CI]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CP'
				) > 0
			THEN 1
		ELSE 0
		END [CP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DA'
				) > 0
			THEN 1
		ELSE 0
		END [DA]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DF'
				) > 0
			THEN 1
		ELSE 0
		END [DF]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DR'
				) > 0
			THEN 1
		ELSE 0
		END [DR]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DS'
				) > 0
			THEN 1
		ELSE 0
		END [DS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'ED'
				) > 0
			THEN 1
		ELSE 0
		END [ED]
	,-- Cornerstone does not have this Column
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'OH'
				) > 0
			THEN 1
		ELSE 0
		END [OH]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'OS'
				) > 0
			THEN 1
		ELSE 0
		END [OS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'QP'
				) > 0
			THEN 1
		ELSE 0
		END [QP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'RA'
				) > 0
			THEN 1
		ELSE 0
		END [RA]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'SR'
				) > 0
			THEN 1
		ELSE 0
		END [SR]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'NR'
				) > 0
			THEN 1
		ELSE 0
		END [NR]
	,-- Cornerstone does not have this Column
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'NA'
				) > 0
			THEN 1
		ELSE 0
		END [NA]
	,-- Cornerstone does not have this Column
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'ST'
				) > 0
			THEN 1
		ELSE 0
		END [ST]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'TB'
				) > 0
			THEN 1
		ELSE 0
		END [TB]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'TS'
				) > 0
			THEN 1
		ELSE 0
		END [TS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'UP'
				) > 0
			THEN 1
		ELSE 0
		END [UP]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'WD'
				) > 0
			THEN 1
		ELSE 0
		END [WD]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'WI'
				) > 0
			THEN 1
		ELSE 0
		END [WI]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'WS'
				) > 0
			THEN 1
		ELSE 0
		END [WS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'IS'
				) > 0
			THEN 1
		ELSE 0
		END [IS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'NC'
				) > 0
			THEN 1
		ELSE 0
		END [NC]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'MB'
				) > 0
			THEN 1
		ELSE 0
		END [MB]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'RH'
				) > 0
			THEN 1
		ELSE 0
		END [RH]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'RI'
				) > 0
			THEN 1
		ELSE 0
		END [RI]
	,-- Cornerstone does not have this Column
	CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'CR'
				) > 0
			THEN 1
		ELSE 0
		END [CR]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'LS'
				) > 0
			THEN 1
		ELSE 0
		END [LS]
	,CASE 
		WHEN (
				SELECT COUNT(notecode)
				FROM dbo.#Notes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode = 'DW'
				) > 0
			THEN 1
		ELSE 0
		END [DW]
	,ISNULL(Q1.Answer, Q1_b.Answer) [Q1]
	,ISNULL(Q2.Answer, Q2_b.Answer) [Q2]
	,ISNULL(Q3.Answer, Q3_b.Answer) [Q3]
	,ISNULL(Q4.Answer, Q4_b.Answer) [Q4]
	,ISNULL(Q5.Answer, Q5_b.Answer) [Q5]
	,ISNULL(Q6.Answer, Q6_b.Answer) [Q6]
	,ISNULL(Q7.Answer, Q7_b.Answer) [Q7]
	,substring(mi.note, 1, (len(mi.note) - 3)) AS miles
	,MAX(cast(orders.DLActualArrive AS TIME(0))) [DLActualArriveTime]
	,MAX(cast(orders.DLActualDepart AS TIME(0))) [DLActualDepartTime]
FROM #Orders orders
OUTER APPLY (
	SELECT TOP 1 *
	FROM #Orders idp
	WHERE idp.PartnerID = orders.PartnerID
		AND idp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		AND idp.JobRecID <> orders.JobRecID
		AND idp.JobType = orders.JobType
	) idp
OUTER APPLY (
	SELECT TOP 1 substring(ordn.note, 23, 11) note
	FROM dbo.#Notes ordn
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
INNER JOIN dbo.tagnet_appointmentSPN_partners partners ON orders.partnerid = partners.partnerid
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
	FROM dbo.tagnet_appointmentSPN_Orders
	WHERE jobtype = 'vendor_pickup'
		AND OrderState NOT IN (
			10
			,50
			,82
			)
	) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT min(puzipcode) puzipcode
	FROM dbo.tagnet_appointmentSPN_Orders vp
	WHERE jobtype = 'vendor_pickup'
		AND OrderState NOT IN (
			10
			,50
			,82
			)
		AND vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	) vp2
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
	FROM dbo.tagnet_appointmentSPN_Orders
	WHERE jobtype = 'linehaul'
	) lh ON lh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.#Notes
	WHERE Notecode = 'RE'
	) re ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.#Notes
	WHERE Notecode = '1C'
	) AS call1 ON call1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.#Notes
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
			,'1L'
			,'2L'
			,'3L'
			,'ML'
			,'_1'
			,'_2'
			,'_3'
			,'_4'
			,'*1'
			,'*2'
			,'*3'
			,'*4'
			)
	) AS contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.#Notes
	WHERE Notecode = 'SO'
	) AS SO ON SO.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
	FROM dbo.tagnet_appointmentSPN_Orders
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
OUTER APPLY (
	SELECT TOP 1 pon.partnerprimaryorderid
		,pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE ORDERS.PartnerID = PON.PartnerID -- This fisrt where is not included in Cornerstone, should not matter though 
		AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
		AND notecode = 'Distance'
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
	JOIN dbo.#Orders Orders2 ON Orders2.JobRecID = jr.JobRecID
	WHERE 1 = 1
		AND ORDERS2.PARTNERid = ORDERS.PARTNERID -- THIS one is not on the Cornerstone one
		AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		AND dr.ResourceID = jr.ResourceID
		AND orders2.JobRecID = jr.JobRecID
		AND ew.EventWindowID = dr.EventWindowID
		AND orders2.jobtype = 'Delivery'
	ORDER BY DR.EventDate DESC
	) ScheduledFor
OUTER APPLY (
	SELECT MIN(ome.movementdate) onb
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
	JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
	WHERE ORD.PARTNERID = ORDERS.PARTNERID
		AND ord.partnerprimaryorderid = Orders.partnerprimaryorderid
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
		AND MovementCode IN (
			'SetOnboardScan'
			,'SetTruckLoad'
			,'SetTruckUnload'
			)
	GROUP BY partnerprimaryorderid
	) Onbdate
OUTER APPLY (
	SELECT windowstart
	FROM tagnet_AppointmentSPN_PartnerAddressPoints pap
	WHERE pap.partnerprimaryorderid = orders.partnerprimaryorderid
		AND pap.AddressType = 'LD'
	) pap
WHERE orders.ServiceProviderID NOT IN (
		SELECT ServiceProviderID
		FROM tagnet_AppointmentSPN_ServiceProviders
		WHERE ISNULL(MasterSPCode, '') <> ''
		)
-- No Final Mile
--and orders.PartnerPrimaryOrderID = '775U1801482'
--AND orders.ServiceLevel = 'Unattended'
--AND Orders.PartnerID in ('725','589')
--AND Orders.PartnerID IN('40','335','435','439')
--and orders.PartnerID in ('353', '687', '715', '757', '759')
--and orders.PartnerID in ('607', '609', '813')
--and orders.PartnerID in ('863')
--and vp2.PUZipcode in ('47540')
--and PartnerReference1 = 'C4014088'
--AND partners.Partnername like '%Crate%'
--AND partners.Partnername like '%RST Brands%'
--AND partners.Partnername like '%iFit%'
--AND partners.Partnername like '%Residential Direct%'
--AND headers.shippername like '%Flexstee%'
--AND LD.State = 'IN'
--AND Reference2 = '%L701%'
--AND partners.PartnerName LIKE '%HNRY%'
--AND orders.PartnerPrimaryOrderID = '165U91239'
--AND Orders.PartnerID IN(
--'2')
--AND headers.shippername like '%FPK - Birmingham - AL001%'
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
	,ul.STATE
	,ld.STATE
	,Headers.DateAdded
	,scheduledfor.OverrideWindowStart
	,scheduledfor.OverrideWindowEnd
	,scheduledfor.StartTime
	,scheduledfor.EndTime
	,orders.JobRecID
	,mi.note
	,pap.windowstart
	,orders.PartnerID
	,onbdate.onb
	,fa.note
	,fod.note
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
--origin.DLName
--notes.NoteCode
ORDER BY orders.PartnerPrimaryOrderID
