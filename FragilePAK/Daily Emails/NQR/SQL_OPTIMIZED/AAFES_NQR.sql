-- SQL_OPTIMIZED: no change needed - identical to sql/AAFES_NQR.sql (already runs in about a second on the server).
-- SqlQueriesCurrentlyRunning
DROP TABLE

IF EXISTS #Orders
	DROP TABLE

IF EXISTS #Notes
	SELECT *
	INTO #Orders
	FROM tagnet_AppointmentSPN_Orders orders
	WHERE Orders.PartnerID IN (1378,1380,1382,263)
		AND orders.dlactualarrive BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 8, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
		AND orders.orderstate IN (5)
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
	,firstUnload.movementdate [FirstUnload]
	,onbdate.onb [Onboard]
	,MIN(lh.PUactualarrive) [FirstLineHaul Depart]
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
					AND notecode = 'NR'
				) > 0
			THEN 1
		ELSE 0
		END [NR]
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
	,
	--CASE WHEN (SELECT COUNT(notecode) FROM dbo.#Notes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'SS') > 0 THEN 1 ELSE 0 END [SS],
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
	,CASE 
		WHEN COUNT(ld.ServiceProviderID) > 0
			THEN 'FM'
		ELSE 'LH'
		END AS [TYPE]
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
	FROM tagnet_AppointmentSPN_Orders
	WHERE jobtype = 'vendor_pickup'
		AND OrderState NOT IN (
			10
			,50
			,82
			)
	) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT TOP 1 substring(ordn.note, 23, 11) note
	FROM dbo.#Notes ordn
	WHERE ordn.partnerid = orders.PartnerID
		AND ordn.partnerprimaryorderId = orders.partnerprimaryorderID
		AND username IN ('TAGNET')
		AND ordn.notecode = 'FA'    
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
		,zipcode
		,STATE
	FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
	WHERE addresstype = 'ul'
	) ul ON ul.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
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
		,puzipcode
		,PUActualArrive
		,DLActualArrive
	FROM tagnet_AppointmentSPN_Orders
	WHERE jobtype = 'linehaul'
	) lh ON lh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT TOP 1 pon.partnerprimaryorderid
		,pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE notecode = 'Distance'
		AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
	) mi
LEFT JOIN (
	SELECT orders.partnerprimaryorderid
		,lomejobrec.movementdate
		,lomejobrec.MovementFacilityId
		,lomejobrec.MovementCode
		,lomejobrec.MovementText
	FROM tagnet_AppointmentSPN_Orders orders
	LEFT JOIN (
		SELECT ome.*
		FROM (
			SELECT jobrecid
				,MIN(MovementDate) lmd
			FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents
			WHERE movementcode IN ('SetTruckUnload')
			GROUP BY jobrecid
			) AS lome
		INNER JOIN dbo.tagnet_AppointmentSPN_OrderMovementEvents ome ON ome.JobRecID = lome.JobRecID
			AND ome.MovementDate = lome.lmd
		) lomejobrec ON orders.JobRecID = lomejobrec.JobRecID
	LEFT JOIN (
		SELECT partnerprimaryorderid
			,MIN(movementdate) lmd
		FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
		LEFT JOIN tagnet_AppointmentSPN_Orders b ON a.jobrecid = b.JobRecID
		WHERE movementcode IN ('SetTruckUnload')
		GROUP BY partnerprimaryorderid
		) pro ON pro.partnerprimaryorderid = orders.partnerprimaryorderid
	WHERE (
			pro.lmd = lomejobrec.movementdate
			OR pro.lmd IS NULL
			)
	GROUP BY orders.partnerprimaryorderid
		,lomejobrec.movementdate
		,lomejobrec.MovementFacilityId
		,lomejobrec.MovementCode
		,lomejobrec.MovementText
	) firstUnload ON firstUnload.partnerprimaryorderid = orders.partnerprimaryorderid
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
			,'1l'
			,'2l'
			,'3l'
			,'SO'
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
	SELECT MIN(ome.movementdate) onb
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
	JOIN tagnet_AppointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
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
	,onbdate.onb
	,Ref.Reference
	,orders.dlname
	,orders.OrderStatus
	,firstUnload.movementdate
	,vp.PUZipcode
	,orders.PUZipcode
	,orders.DLZipcode
	,ul.STATE
	,Headers.DateAdded
	,orders.JobRecID
	,mi.note
	,orders.PartnerID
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
ORDER BY orders.PartnerPrimaryOrderID;
