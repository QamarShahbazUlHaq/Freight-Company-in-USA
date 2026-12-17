 DECLARE @LookbackDays INT=60


DROP TABLE IF EXISTS caching.FCT_TEMP_Aditional_Time_On_Site;
SELECT vr.[Username]
	,ap.servicelevel
	,ap.PartnerPrimaryOrderID
	,par.PartnerName
	,ap.[MasterSP]
	,re.region
	,ap.JobType
	,CASE 
		WHEN [ValidationStatus] = 'INVALID_TIMING'
			THEN 'VALID'
		WHEN lower(ap.ORDERSTATUS) LIKE '%attempt%'
			THEN 'VALID' 
		WHEN 
			CASE 
				WHEN DATEDIFF(minute, [StartDateTime], [EndDateTime]) - free.timeinminutes < 0
					THEN 0
				ELSE DATEDIFF(minute, [StartDateTime], [EndDateTime]) - free.timeinminutes
				END = 0
			AND vr.StartDistanceFromLocation < 800
			AND vr.EndDistanceFromLocation < 800
			THEN 'VALID'
		WHEN ValidationStatus = 'INVALID_BOTH'
			THEN 'INVALID'
		WHEN ValidationStatus = 'INVALID_DISTANCE'
			THEN 'INVALID'
		WHEN ValidationStatus = 'ERROR'
			THEN 'INVALID'
		ELSE ValidationStatus
		END AS ValidationStatus
	,DATEDIFF(minute, [StartDateTime], [EndDateTime]) AS ActualTimeOnSite
	,CASE 
		WHEN DATEDIFF(minute, [StartDateTime], [EndDateTime]) - free.timeinminutes < 0
			THEN 0
		ELSE DATEDIFF(minute, [StartDateTime], [EndDateTime]) - free.timeinminutes
		END [billable time]
	,[ValidationNotes]
	,StartDateTime
	,EndDateTime
	,onotes.Note
	,CASE 
		WHEN ap.JobType = 'PICKUP'
			THEN ap.PUZipcode
		ELSE ap.DLZipcode
		END AS Zipcode
	,vr.StartDistanceFromLocation
	,vr.EndDistanceFromLocation
into	caching.FCT_TEMP_Aditional_Time_On_Site
FROM SQLSERVER02.[eDemand].[dbo].[LocationValidationResults] vr
CROSS APPLY 
(
	SELECT (
			CASE 
				WHEN isnull(sp.masterspcode, ' ') <> ' '
					THEN sp.masterspcode
				ELSE o.serviceproviderid
				END
			) [MasterSP]
		,o.*
	FROM tagnet_AppointmentSPN_Orders o
	LEFT JOIN tagnet_AppointmentSPN_ServiceProviders sp 
		ON sp.serviceproviderid = o.serviceproviderid
	WHERE o.JobRecID = vr.JobRecID
) ap
LEFT JOIN caching.FCT_TEMP_FC12regions re ON ap.[MasterSP] = re.FC1
OUTER APPLY (
	SELECT TOP 1 *
	FROM dbo.tagnet_AppointmentSPN_OrderNotes
	WHERE PartnerID = ap.PartnerID
		AND PartnerPrimaryOrderID = ap.PartnerPrimaryOrderID
		AND NoteCode = 'TM'
	) onotes
OUTER APPLY (
	SELECT *
	FROM edemand.PartnerServiceLevelsWithAdditionalTime ad
	WHERE ad.PartnerID = ap.PartnerID
		AND ad.Servicelevel = ap.servicelevel
	) free
INNER JOIN dbo.tagnet_AppointmentSPN_Partners par ON par.PartnerID = ap.PartnerID
WHERE cast(vr.StartDateTime AS DATE) between [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1) AND     Getdate();


WITH cte AS
(
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY PartnerPrimaryOrderID
               ORDER BY PartnerPrimaryOrderID
           ) AS rn
    FROM caching.FCT_TEMP_Aditional_Time_On_Site
)
DELETE FROM cte
WHERE rn > 1;
	 

DROP TABLE IF EXISTS caching.FCT_TEMP_Booties_And_Gloves;
SELECT *
	into caching.FCT_TEMP_Booties_And_Gloves
FROM dbo.vw_tagnet_BootiesGloves
	WHERE
		[DLDate] BETWEEN [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1) AND     Getdate()
		OR [DLDate] BETWEEN [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1) AND     Getdate();
 
	
DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_LostFreight;
SELECT DISTINCT NoteCode
	,CAST(NoteDate AS DATE) NoteDate
	,CASE 
		WHEN spn.ServiceProviderID IS NOT NULL
			THEN spn.ServiceProviderID
		WHEN mvmt.MovementCode = 'DELIVERED'
			THEN mvmt.ServiceProviderID
		WHEN mvmt.MovementCode = 'DELIVEREDNOTSCANNED'
			THEN mvmt.ServiceProviderID
		WHEN mvmt.MovementCode = 'EndOfDayScan'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode = 'Inventory'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode = 'Location'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode = 'OutForDelivery'
			THEN mvmt.ServiceProviderID
		WHEN mvmt.MovementCode = 'SetOnboardScan'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode = 'SetTruckLoad'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode = 'SetTruckUnload'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode = 'Unship'
			THEN mvmt.MovementFacilityId
		WHEN mvmt.MovementCode IS NULL
			THEN 'Vendor'
		ELSE 'Unknown'
		END AS [Location]
	,ton.PartnerPrimaryOrderID
	,par.PartnerName
	,par.PartnerID
	into caching.FCT_TEMP_Scorecard_LostFreight
FROM tagnet_AppointmentSPN_OrderNotes ton
INNER JOIN tagnet_AppointmentSPN_Orders tao ON tao.PartnerPrimaryOrderID = ton.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT TOP 1 *
	FROM tagnet_AppointmentSPN_OrderMovementEventsByPro
	WHERE PartnerID = ton.PartnerID
		AND PartnerPrimaryOrderID = ton.PartnerPrimaryOrderID
		AND MovementCode IN (
			'DELIVERED'
			,'DELIVEREDNOTSCANNED'
			,'EndOfDayScan'
			,'Inventory'
			,'Location'
			,'OutForDelivery'
			,'SetOnboardScan'
			,'SetTruckLoad'
			,'SetTruckUnload'
			,'Unship'
			)
	ORDER BY MovementDate DESC
	) AS mvmt
INNER JOIN tagnet_AppointmentSPN_Partners par ON par.PartnerID = tao.PartnerID
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = TRIM(ton.Note)
WHERE ton.NoteCode = 'LF'
	AND CAST(NoteDate AS DATE) >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1)
	AND CAST(NoteDate AS DATE) <= Getdate();




DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_Reschedules;
SELECT ton.username
	,ord.ServiceProviderID
	,NOteCode
	,NoteDate
	,ord.partnerid
	,ton.PartnerPrimaryOrderID
	,Note
	,getdate() LoadDate
	into caching.FCT_TEMP_Scorecard_Reschedules
FROM tagnet_AppointmentSPN_OrderNotes ton
CROSS APPLY (
	SELECT TOP 1 *
	FROM tagnet_AppointmentSPN_Orders ord
	WHERE ord.partnerprimaryorderid = ton.partnerprimaryorderid
		AND JobType = 'DELIVERY'
	) ord
WHERE NoteCode IN (
		'SR'
		,'TB'
		,'FF'
		)
	AND NoteDate >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1)
	AND NoteDate <= Getdate();

 
DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_TPS;
SELECT ppr.[ServiceProviderID] [FC]
	,CAST([AddedToTable] AS DATE) [ddate]
	,ppr.Orderstatus
	,ppr.PartnerprimaryorderID
	,ppr.Lastscan
	,orders.partnerid
	,ppr.Jobtype
	,ppr.ConsigneeName
	,AVG(CAST(Numberofdays AS DECIMAL(10, 2))) [PPRDays]
	,getdate() LoadDate
	into caching.FCT_TEMP_Scorecard_TPS
FROM [LV-Reporting].[tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] ppr
INNER JOIN tagnet_appointmentSPN_Orders orders ON orders.partnerprimaryorderid = ppr.partnerprimaryorderid
WHERE CAST([AddedToTable] AS DATE) >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1)
	AND CAST([AddedToTable] AS DATE) <= Getdate()
	AND (
		(
			ppr.Orderstatus IN (
				'Dock Search'
				,'Onboard Required'
				,'Onboard Required w BOL'
				,'Photos Needed'
				,'Photos Needed - Packaged Return'
				,'PODS Needed'
				,'Returns Needing Onboard'
				)
			OR LEFT(ppr.Orderstatus, 16) = 'Resources Needed'
			)
		)
GROUP BY ppr.[ServiceProviderID]
	,CAST([AddedToTable] AS DATE)
	,ppr.ORDERSTATUS
	,ppr.PARTNERPRIMARYORDERID
	,LASTSCAN
	,ppr.JOBTYPE
	,orders.partnerid
	,ppr.CONSIGNEENAME;
 
DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_FirstAvailable;
SELECT orders.partnerid
	,isnull(CASE 
			WHEN spn.MasterSPCode = ''
				THEN NULL
			ELSE MasterSPCode
			END, orders.serviceproviderid) [FCP]
	,orders.partnerprimaryorderid
	,note.fanote
	,re.NoteDate [RE Date]
	,-- We might need to change this to a.EventDate as the deliveries are using this
	miles.Distance
	,dbo.Parker_GetWeekDayDiff(re.NoteDate, note.fanote) [FA Days]
	,CASE 
		WHEN 0 < miles.distance
			AND miles.Distance <= 50
			THEN '0-50'
		ELSE '51-150+'
		END [Mileage Range]
	,getdate() loadDate
	into caching.FCT_TEMP_Scorecard_FirstAvailable
FROM tagnet_AppointmentSPN_Orders orders
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = orders.ServiceProviderID
LEFT JOIN tagnet_AppointmentDispatchSPN_Job2Resource b ON orders.jobrecid = b.jobrecid
LEFT JOIN tagnet_AppointmentDispatchSPN_DailyResources a ON a.resourceid = b.resourceid
OUTER APPLY (
	SELECT TOP 1 PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.tagnet_AppointmentSPN_OrderNotes ORDN
	WHERE Notecode IN (
			'RE'
			,'IS'
			)
		AND ordn.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	) re
OUTER APPLY (
	SELECT (fa.FADate) fanote
	FROM tagnet_AppointmentSPN_FADate fa
	WHERE fa.partnerprimaryorderid = orders.PartnerPrimaryOrderID
	) note
OUTER APPLY (
	SELECT TOP 1 Distance
	FROM tagnet_Geo_Zipcode2Zone z2z
	INNER JOIN tagnet_Geo_Zipcode2RouteSPN z2r ON z2r.Zipcode = orders.DLZipcode
		AND z2r.IsActiveForNewWork = 1
	INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = z2r.ServiceProviderID
	WHERE z2z.Destination_Zipcode = orders.DLZipcode
		AND z2z.Origin_Zipcode = spn.SPPhysicalZip
		AND z2z.PartnerID = 2
	) miles
WHERE orders.JobType IN ('Delivery')
	AND OrderState NOT IN (
		10
		,50
		,82
		)
	AND re.NoteDate >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1)
	AND re.NoteDate <= Getdate()
	AND note.fanote IS NOT NULL
GROUP BY orders.partnerid
	,isnull(CASE 
			WHEN spn.MasterSPCode = ''
				THEN NULL
			ELSE MasterSPCode
			END, orders.serviceproviderid)
	,orders.partnerprimaryorderid
	,note.fanote
	,a.EventDate
	,miles.Distance
	,re.NoteDate;

DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_EDemand;
	SELECT CAST(a.EventDate AS DATE) [ddate]
		,isnull(CASE 
				WHEN spn.MasterSPCode = ''
					THEN NULL
				ELSE MasterSPCode
				END, a.serviceproviderid) [FC]
		,COUNT(c.PartnerPrimaryOrderID) [Deliveries]
		,c.partnerprimaryorderid
		,c.partnerid
		,c.jobtype
		,SUM((
				CASE 
					WHEN (
							d.eDEMANDResponse IS NULL
							AND e.JobRecID IS NULL
							AND y.JobRecID IS NULL
							AND e1.JobRecID IS NULL
							AND e2.JobRecID IS NULL
							AND e3.JobRecID IS NULL
							AND e4.PartnerPrimaryOrderID IS NULL
							)
						THEN 0
					ELSE 1
					END
				)) AS 'eDemand'
		,SUM(CASE 
				WHEN c.jobtype = 'PICKUP'
					THEN 0
				ELSE DLSCANS.scanned
				END) [OFDscans]
		,SUM(CASE 
				WHEN c.jobtype = 'PICKUP'
					THEN 0
				ELSE onb.onb
				END) [ExpectedScans]
		,CASE 
			WHEN DATEDIFF(minute, pc.MostRecentPrecalldate, C.DLactualarrive) >= 15
				THEN pc.PartnerPrimaryOrderID
			END AS [Orders With Precall]
		,CASE 
			WHEN DATEDIFF(minute, pc.MostRecentPrecalldate, C.DLactualarrive) >= 15
				THEN pc.Precall
			ELSE 0
			END AS precall
		,getdate() LoadDate
		,a.route [Route]
		,dr.DriverUsername [Driver Name]
		,CONCAT (
			format(b.OverrideWindowStart, 't')
			,' - '
			,format(b.OverrideWindowEnd, 't')
			) [Delivery Window]
		into caching.FCT_TEMP_Scorecard_EDemand
	FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
	INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b ON a.[ResourceID] = b.[ResourceID]
	INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] c ON b.JobRecID = c.JobRecID
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[dbo].[tagnet_AppointmentSPN_eDEMANDResponses] d
		WHERE b.JobRecID = d.JobRecID
		) d
	INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = c.ServiceProviderID
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[dbo].[tagnet_AppointmentSPN_eDEMANDSurveys] x
		WHERE x.JobRecID = b.JobRecID
		) e
	OUTER APPLY (
		SELECT COUNT(DISTINCT ome.MovementItem) scanned
		FROM dbo.tagNET_appointmentSPN_Orders ord
		LEFT JOIN dbo.tagnet_AppointmentSPN_OrderMovementEvents ome ON ome.JobRecID = ord.JobRecID
		WHERE 1 = 1
			AND ord.PartnerID = c.PartnerID
			AND ord.partnerprimaryorderid = c.partnerprimaryorderid
			AND ord.JobType IN ('DELIVERY')
			AND ome.MovementCode = 'OutForDelivery'
		) DLSCANS
	OUTER APPLY (
		SELECT SUM(pfi.QuantityOnboarded) onb
		FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
		WHERE 1 = 1
			AND pfi.PartnerID = c.PartnerID
			AND pfi.partnerprimaryorderid = c.partnerprimaryorderid
		) onb
	OUTER APPLY (
		SELECT isnull(count(DISTINCT notes.partnerprimaryorderid), 0) Precall
			,notes.PartnerPrimaryOrderID
			,MIN(notes.NoteDate) AS MostRecentPrecalldate
		FROM dbo.tagnet_appointmentSPN_OrderNotes notes
		WHERE c.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
			AND notes.notecode = 'PC'
		GROUP BY notes.PartnerPrimaryOrderID
		) PC
	OUTER APPLY (
		SELECT TOP 1 [JobRecID]
			,[DriverUsername]
		FROM [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] drinfo
		WHERE drinfo.JobRecID = b.JobRecID
		) dr
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[Edemand].[eDemandCustomerQA_Survey] x
		WHERE x.JobRecID = c.JobRecID
		) y
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[Edemand].[Documents] x
		WHERE x.JobRecID = c.JobRecID
		) e1
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[Edemand].[eDemandCustomerQA_AttachedPhotos] x
		WHERE x.JobRecID = c.JobRecID
		) e2
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[Edemand].[YrcWaybillPdfInfo] x
		WHERE x.JobRecID = c.JobRecID
		) e3
	OUTER APPLY (
		SELECT TOP 1 *
		FROM [tagnet].[Edemand].[ProductPhotos] x
		WHERE x.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID
			AND JobType = c.JobType
		) e4
	WHERE     CAST(a.EventDate AS DATE) >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1)
		AND CAST(a.EventDate AS DATE) <= Getdate()
		AND c.PartnerID NOT IN (
			'999'
			,'3'
			,'9263'
			,'99'
			)
		AND c.JobType IN (
			'DELIVERY'
			,'PICKUP'
			)
		AND c.ServiceLevel != 'Will Call'
	GROUP BY CAST(a.EventDate AS DATE)
		,isnull(CASE 
				WHEN spn.MasterSPCode = ''
					THEN NULL
				ELSE MasterSPCode
				END, a.serviceproviderid)
		,a.route
		,dr.DriverUsername
		,c.partnerid
		,c.jobtype
		,pc.Precall
		,c.partnerprimaryorderid
		,pc.partnerprimaryorderid
		,DATEDIFF(minute, pc.MostRecentPrecalldate, C.DLactualarrive)
		,CONCAT (
			format(b.OverrideWindowStart, 't')
			,' - '
			,format(b.OverrideWindowEnd, 't')
			)
;
DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_ServiceFailures;
	SELECT DISTINCT tao.PartnerPrimaryOrderID
		,CASE 
			WHEN ISNULL(NoteCode, AccessorialCode) = 'Ser'
				THEN 'Service Failure'
			ELSE ISNULL(NoteCode, AccessorialCode)
			END AccessorialCode
		,ISNULL(Note, AccessorialInternalNote) AccessorialInternalNote
		,tao.EventResourceDate
		,tao.DriverUsername
		,tao.ServiceProviderID
		,occ.CreatedDate
		,getdate() LoadDate
		into caching.FCT_TEMP_Scorecard_ServiceFailures
	FROM tagnet_AppointmentDispatchSPN_OrderInfo tao -- DIspatch table, has the event date
	LEFT JOIN tagnet_AppointmentSPN_OrderAccessorials occ ON tao.JobRecID = occ.JobRecID -- find service failures accessorial
	LEFT JOIN dbo.tagnet_appointmentSPN_OrderNotes notes ON -- These are the failure notes unrelated to accessorial
		notes.PartnerID = tao.PartnerID
		AND notes.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
		AND notes.NoteCode IN (
			'NC'
			,'DS'
			)
	WHERE (
			occ.AccessorialCode = 'Service Failure'
			OR notes.NoteCode IS NOT NULL
			) -- Only look at ServiceFailure accessorial and the notes 
		AND tao.EventResourceDate >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1) -- How far back to look
		AND tao.EventResourceDate <= getdate()
		AND EventResourceDate IS NOT NULL;

DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_DeliveryCounts;
SELECT TOP 100 PERCENT cast(a.EventDate AS DATE) AS DeliveryDate
	,--It is event date BUT this will affect SSIS and Tableau logic
	isnull(CASE 
			WHEN spn.MasterSPCode = ''
				THEN NULL
			ELSE MasterSPCode
			END, a.serviceproviderid) ServiceproviderID
	,count(ord.partnerprimaryorderid) NumberOfDeliveries
	into caching.FCT_TEMP_Scorecard_DeliveryCounts
FROM tagnet_AppointmentSPN_Orders ord
INNER JOIN tagnet_AppointmentDispatchSPN_Job2Resource b ON ord.jobrecid = b.jobrecid
LEFT JOIN tagnet_AppointmentDispatchSPN_DailyResources a ON a.resourceid = b.resourceid
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = ord.ServiceProviderID
WHERE ord.PartnerID NOT IN (
		'999'
		,'3'
		,'9263'
		,'99'
		)
	AND ord.OrderState NOT IN (
		10
		,50
		,82
		)
	--AND ord.orderstate IN(5)
	AND ord.JobType IN (
		'DELIVERY'
		,'Pickup'
		)
	AND ord.ServiceLevel != 'Will Call'
	AND CAST(a.EventDate AS DATE) >= [dbo].[AddBusinessDays](GETDATE(), @LookbackDays * - 1)
	AND CAST(a.EventDate AS DATE) <= Getdate()
GROUP BY cast(a.EventDate AS DATE)
	,isnull(CASE 
			WHEN spn.MasterSPCode = ''
				THEN NULL
			ELSE MasterSPCode
			END, a.serviceproviderid)
ORDER BY ServiceProviderID;


DROP TABLE IF EXISTS caching.FCT_TEMP_Miles_zips;
SELECT *
INTO [caching].[FCT_TEMP_Miles_zips]
FROM [LV-Reporting].[tagnet_reporting].[cache].[Miles_zips];

DROP TABLE IF EXISTS caching.FCT_TEMP_FC12regions;
SELECT *
INTO [caching].[FCT_TEMP_FC12regions]
FROM [LV-Reporting].[tagnet_reporting].[cache].[FC12regions];


 
DROP TABLE IF EXISTS caching.FCT_TEMP_Scorecard_NPS_Data;
SELECT [Option]
	,tao.PartnerID
	,PartnerPrimaryOrderID
	,par.PartnerName
	,JobType
	,tao.DLActualArrive
	,ServiceLevel
	,isnull(CASE 
			WHEN spn.MasterSPCode = ''
				THEN NULL
			ELSE MasterSPCode
			END, tao.ServiceProviderID) [ServiceProviderID]
	,DriverUsername
	,OrderStatus
	,EventResourceDate
	,(
		CASE 
			WHEN [option] BETWEEN 1
					AND 6
				THEN - 1 -- Negative
			WHEN [option] BETWEEN 7
					AND 8
				THEN 0 -- Neutral
			WHEN [option] BETWEEN 9
					AND 10
				THEN 1 -- Positive
			END
		) [Classification]
	into caching.FCT_TEMP_Scorecard_NPS_Data
FROM [tagnet].[Edemand].[eDemandCustomerQA_Survey] su
INNER JOIN [tagnet].[Edemand].eDemandCustomerQA_PossibleOptions po ON po.QuestionId = su.QuestionId
	AND su.OptionId = po.id
INNER JOIN tagnet_AppointmentDispatchSPN_OrderInfo tao ON tao.JobRecID = su.JobRecID
INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = tao.ServiceProviderID
INNER JOIN tagnet_AppointmentSPN_Partners par ON par.PartnerID = tao.PartnerID
WHERE su.QuestionId IN (
		12 -- Pickup
		,11 -- delivery
		)
	AND EventResourceDate >= [dbo].[AddBusinessDays](getdate(), - 1 * @LookbackDays)
ORDER BY su.[CreatedAtUtc] DESC;





WITH cte AS
(
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY PartnerPrimaryOrderID
               ORDER BY PartnerPrimaryOrderID
           ) AS rn
    FROM caching.FCT_TEMP_Scorecard_NPS_Data
)
DELETE FROM cte
WHERE rn > 1;