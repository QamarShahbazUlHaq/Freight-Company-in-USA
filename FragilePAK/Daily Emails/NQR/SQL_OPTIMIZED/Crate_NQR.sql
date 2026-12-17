-- SQL_OPTIMIZED: no change needed - identical to sql/Crate_NQR.sql (already runs in about a second on the server).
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
		AND Orders.PartnerID IN (
			'213'
			,'208'
			,'209'
			,'212'
			,'210'
			,'211'
			,'272'
			,'355'
			,'274'
			,'553'
			,'355'
			)
		AND orders.ServiceProviderID NOT IN (
			    SELECT ServiceProviderID
			FROM tagnet_AppointmentSPN_ServiceProviders    
			WHERE ISNULL(MasterSPCode, '') <> ''
			)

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

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

SELECT partners.Partnername [Customer Name]
	,orders.partnerprimaryorderid [PRO Number]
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
			THEN MIN(lh.PUZipcode)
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
	,onbdate.onb [Onboard]
	,MIN(lh.PUactualarrive) [FirstLineHaul Depart]
	,MAX(lh.dlactualarrive) [LastLineHaul Arrive]
	,isnull(MAX(re.notedate), max((lh.dlactualarrive))) [RE Date]
	,MIN(contact1.notedate) [1st Contact]
	,MIN(call1.notedate) [First Contact]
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
	,(
		SELECT MAX(DR.EventDate)
		FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
			,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
		WHERE dr.ResourceID = jr.ResourceID
			AND orders.JobRecID = jr.JobRecID
		) [Scheduled For]
	,fa.note [First Availble (FA)]
	,fod.note [First Availble (CP)]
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
				)
		) [Total Contacts]
	,
	--exception notes count columns
	CASE 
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
	,CASE 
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
					AND notecode = 'NA'
				) > 0
			THEN 1
		ELSE 0
		END [NA]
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
					AND notecode = 'RI'
				) > 0
			THEN 1
		ELSE 0
		END [RI]
	,CASE 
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
	,
	/*CASE WHEN (SELECT COUNT(notecode) FROM dbo.#Notes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'X?') > 0 THEN 1 ELSE 0 END [X?],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XA') > 0 THEN 1 ELSE 0 END [XA],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XD') > 0 THEN 1 ELSE 0 END [XD],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XO') > 0 THEN 1 ELSE 0 END [XO],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XQ') > 0 THEN 1 ELSE 0 END [XQ],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XR') > 0 THEN 1 ELSE 0 END [XR],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XS') > 0 THEN 1 ELSE 0 END [XS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XT') > 0 THEN 1 ELSE 0 END [XT],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XU') > 0 THEN 1 ELSE 0 END [XU],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XZ') > 0 THEN 1 ELSE 0 END [XZ],
--eDemand Survey response columns*/
	Q1.Answer [Q1]
	,Q2.Answer [Q2]
	,Q3.Answer [Q3]
	,Q4.Answer [Q4]
	,Q5.Answer [Q5]
	,Q6.Answer [Q6]
	,Q7.Answer [Q7]
	,
	--dq1.AnswerText [DQ1],
	dq1.AnswerText [DQ1]
	,dq2.AnswerText [DQ2]
	,dq3.AnswerText [DQ3]
	,dq4.AnswerText [DQ4]
	,dq5.AnswerText [DQ5]
	,
	--dq7.AnswerText [DQ7],
	--dq8.AnswerText [DQ8],
	--dq9.AnswerText [DQ9],
	--dq10.AnswerText [DQ10],
	--dq11.AnswerText [DQ11],
	dq6.AnswerText [DQ6]
	,NULL AS [DQ7]
	,substring(mi.note, 1, (len(mi.note) - 3)) AS miles
	,MAX(cast(orders.DLActualArrive AS TIME(0))) [DLActualArriveTime]
	,MAX(cast(orders.DLActualDepart AS TIME(0))) [DLActualDepartTime]
FROM #Orders orders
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
			)
	) AS contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.#Notes
	WHERE Notecode = 'SO'
	) AS SO ON SO.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT TOP 1         substring(ordn.note, 23, 11) note    
	FROM dbo.#Notes ordn    
	WHERE ordn.partnerid = orders.PartnerID        
		AND ordn.partnerprimaryorderId = orders.partnerprimaryorderID        
		AND username IN ('TAGNET')        
		AND ordn.notecode = 'FA'     --and 
		   
	ORDER BY ordn.notedate
	) fa
OUTER APPLY (
	SELECT TOP 1         substring(n.note, 72, 11) note    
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
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Based on what''s happening in the world today, is there any reason%'
) DQ1 on DQ1.JobRecID = orders.JobRecID*/
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,Question
		,AnswerText
	FROM [tagnet_report].[vw_post_delivery_survey_automation_allTime]
	WHERE question LIKE '%On a scale of 1 to 5 with 5 being the best score, how would you rate the overall experience of receiving a furniture delivery from FragilePAK?%'
	) DQ1 ON orders.partnerprimaryorderid = DQ1.partnerprimaryorderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,Question
		,AnswerText
	FROM [tagnet_report].[vw_post_delivery_survey_automation_allTime]
	WHERE question LIKE '%On a scale of 1 to 5 with 5 being the best score, how likely are you to recommend Crate & Barrel/CB2 to a friend or family member based on your recent delivery experience?%'
	) DQ2 ON orders.partnerprimaryorderid = DQ2.partnerprimaryorderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,Question
		,AnswerText
	FROM [tagnet_report].[vw_post_delivery_survey_automation_allTime]
	WHERE question LIKE '%Did the delivery team arrive on time and handle your furniture with care and professionalism?%'
	) DQ3 ON orders.partnerprimaryorderid = DQ3.partnerprimaryorderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,Question
		,AnswerText
	FROM [tagnet_report].[vw_post_delivery_survey_automation_allTime]
	WHERE question LIKE '%Were you satisfied with the condition of your furniture upon delivery?%'
	) DQ4 ON orders.partnerprimaryorderid = DQ4.partnerprimaryorderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,Question
		,AnswerText
	FROM [tagnet_report].[vw_post_delivery_survey_automation_allTime]
	WHERE question LIKE '%Did the delivery team cause any damage to your residence?%'
	) DQ5 ON orders.partnerprimaryorderid = DQ5.partnerprimaryorderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,Question
		,AnswerText
	FROM [tagnet_report].[vw_post_delivery_survey_automation_allTime]
	WHERE question LIKE '%What improvements or comments would you like to share about our furniture delivery process?%'
	) DQ6 ON orders.partnerprimaryorderid = DQ6.partnerprimaryorderID
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Are you missing any portion%'
) DQ2 on DQ2.JobRecID = orders.JobRecID

LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Was the delivery team prompt%'
) DQ3 on DQ3.JobRecID = orders.JobRecID

LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Was there any damage to the external package%'
) DQ4 on DQ4.JobRecID = orders.JobRecID

LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Was there any damage to your residence%'
) DQ5 on DQ5.JobRecID = orders.JobRecID

LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Was your merchandise received%'
) DQ6 on DQ6.JobRecID = orders.JobRecID */
OUTER APPLY (
	SELECT MIN(ome.movementdate) onb
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
	JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
	WHERE MovementFacilityId NOT IN (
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
		AND ord.partnerprimaryorderid =  Orders.partnerprimaryorderid -- Change reference  OrderHeaders.
	GROUP BY partnerprimaryorderid
	) Onbdate
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'This shipment will be scheduled on a Multi Day run%'
) DQ7 on DQ7.JobRecID = orders.JobRecID*/
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Does your building have a freight elevator%'
) DQ8 on DQ8.JobRecID = orders.JobRecID*/
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'Does your building require a Certificate of Insurance%'
) DQ9 on DQ9.JobRecID = orders.JobRecID*/
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question like 'In these challenging times our number one concern is the health%'
) DQ10 on DQ10.JobRecID = orders.JobRecID*/
/*LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question = 'Is your residence on a military base?'
) DQ11 on DQ11.JobRecID = orders.JobRecID*/
/*
LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question = 'Can you please rate your overall delivery experience?'
) DQ12 on DQ12.JobRecID = orders.JobRecID

LEFT JOIN (SELECT
o.JobRecID,
a.AnswerText
FROM config.tagnet_AppointmentSPN_DynamicQaQuestions q
left join dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
on a.DynamicQaQuestionId = q.DynamicQaQuestionId
left join dbo.tagnet_AppointmentSPN_Orders o
on o.JobRecID = a.JobRecId
WHERE q.Question = 'Any other comments pertaining to your delivery experience?'
) DQ13 on DQ13.JobRecID = orders.JobRecID
*/
OUTER APPLY (
	SELECT TOP 1 pon.partnerprimaryorderid
		,pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE notecode = 'Distance'
		AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
	) mi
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
	,onbdate.onb
	,ul.STATE
	,Headers.DateAdded
	,orders.JobRecID
	,orders.PartnerID
	,Q1.Answer
	,Q2.Answer
	,Q3.Answer
	,Q4.Answer
	,Q5.Answer
	,Q6.Answer
	,Q7.Answer
	,FA.NOTE
	,FOD.NOTE
	,
	--dq1.AnswerText,
	dq1.AnswerText
	,dq2.AnswerText
	,dq3.AnswerText
	,dq4.AnswerText
	,dq5.AnswerText
	,
	--dq7.AnswerText,
	--dq8.AnswerText,
	--dq9.AnswerText,
	--dq10.AnswerText,
	--dq11.AnswerText,
	dq6.AnswerText
	,
	--dq7.AnswerText,
	mi.note
ORDER BY orders.PartnerPrimaryOrderID
