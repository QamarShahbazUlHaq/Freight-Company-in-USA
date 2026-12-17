DECLARE @StartDate DATE = '2026-01-05'
DECLARE @EndDate   DATE = '2026-01-11'

WHILE @StartDate <= GETDATE()   -- adjust limit if needed
BEGIN


	-- Onboard by Care 
	delete from dbo.FCT_CUSTOMER_CARE_DASHBOARD
	where team='Customer Care'
	and Kpi_Name='Onboard By Care'
	and Start_Date =@StartDate
	and End_Date=@EndDate;
	
	INSERT INTO dbo.FCT_CUSTOMER_CARE_DASHBOARD
	SELECT  
	'Customer Care',
	CASE 
		WHEN tasp.CustomerCareAssignee IS NULL OR tasp.CustomerCareAssignee = ''
			THEN 'Unassigned' 
		ELSE tasp.CustomerCareAssignee 
	END AS CustomerCareAssignee,
	P.PartnerName,
	'Onboard By Care',
	@StartDate,
	@EndDate,
	COUNT(DISTINCT onbscan.PartnerPrimaryOrderID)
	FROM dbo.tagnet_appointmentSPN_ORders orders
	INNER JOIN 
	(
		SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
		FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
		INNER JOIN dbo.tagnet_appointmentSPN_Orders b 
			ON b.jobrecid = a.JobRecID
		WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
		AND MovementFacilityId NOT IN 
		('ASN','NC012','IL012','WA029','DDDC','WDDC','WCDC','ACKTX','CA043',
		 'CO007','LVSAC','NC011','NJ008','SCDCH','SCDCO','SCDDP','SCDDV','SCDPT')
		GROUP BY b.PartnerPrimaryOrderID
	) onbscan 
		ON onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN dbo.CC_Partner_To_Team_Mapping tasp 
		ON orders.PartnerID = tasp.PartnerID 
	LEFT JOIN dbo.tagnet_appointmentSPN_partners P
		  ON orders.PartnerID=P.PartnerID
	WHERE onbscan.onb BETWEEN @StartDate AND @EndDate
	AND OrderState NOT IN (10,50,82)
	GROUP BY  
	CASE 
		WHEN tasp.CustomerCareAssignee IS NULL OR tasp.CustomerCareAssignee = ''
			THEN 'Unassigned' 
		ELSE tasp.CustomerCareAssignee
	END,
	P.PartnerName;
	
	
	
	
	-- Catamaran Outbound and Inbound KPIS
	
	
	delete from dbo.FCT_CUSTOMER_CARE_DASHBOARD
	where team='Customer Care'
	and Kpi_Name in ('Catamaran Outbound Messages', 'Catamaran Inbound Messages')
	and Start_Date =@StartDate
	and End_Date=@EndDate;

		
	INSERT INTO dbo.FCT_CUSTOMER_CARE_DASHBOARD
	SELECT  
	'Customer Care',
	CASE 
		WHEN tasp.CustomerCareAssignee IS NULL OR tasp.CustomerCareAssignee = ''
			THEN 'Unassigned' 
		ELSE tasp.CustomerCareAssignee 
	END AS CustomerCareAssignee
	,P.PartnerName
	,CASE WHEN source='Tagnet' 
		THEN 'Catamaran Outbound Messages'
		ELSE 'Catamaran Inbound Messages'
		End 
	,@StartDate
	,@EndDate
	,COUNT(*)
	FROM [dbo].[tagnet_Catamaran_AuditLog]  a
	LEFT JOIN dbo.CC_Partner_To_Team_Mapping tasp 
		ON a.PartnerID = tasp.PartnerID
	LEFT JOIN dbo.tagnet_appointmentSPN_partners P
		ON a.PartnerID=P.PartnerID
	where CreatedDate between @StartDate AND @EndDate
	and Action in ('Create Order Attribute','Sent a Message')
	group by CASE 
		WHEN tasp.CustomerCareAssignee IS NULL OR tasp.CustomerCareAssignee = ''
			THEN 'Unassigned' 
		ELSE tasp.CustomerCareAssignee
		END	,
		P.PartnerName,
		CASE WHEN source='Tagnet' 
		THEN 'Catamaran Outbound Messages'
		ELSE 'Catamaran Inbound Messages'
		End 
	  



-- move dates forward 7 days
SET @StartDate = DATEADD(DAY, 7, @StartDate)
SET @EndDate   = DATEADD(DAY, 7, @EndDate)


END