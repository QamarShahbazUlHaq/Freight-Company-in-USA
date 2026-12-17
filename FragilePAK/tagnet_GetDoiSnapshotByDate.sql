USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[tagnext_GetDoiSnapshotByDate_Report]    Script Date: 8/28/2025 5:55:30 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE PROC [dbo].[tagnext_GetDoiSnapshotByDate_Report]
(@StartDate DATETIME, @EndDate DATETIME)
AS
BEGIN

	PRINT 'Starting'
	SELECT 

		 DoiReportSnapshotId
		,DatetimeAdded
		,CurrentDate
		,ServiceProviderID
		,DaysOnHand
		,DaysOnHandExt
		,DeliverableOrders
		,NotDeliverableOrders
		,OpenOrders
		,OpenOrdersPercent
		,OpenUnscheduled
		,ResourcesNeeded
		,PodsNeeded
		,PhotosNeeded
		,DockSearch
		,Delivered2DaysAgo
		,Delivered7DaysAvg
		,Delivered8to14DaysAvg
		,Delivered28DaysAvg
		,Received7DaysAvg
		,Receivedd8to14DaysAvg
		,Received28DaysAvg
		,NetFlowLast7Days
		,NetFlowPriorWeek
		,NetFlowLastMonth
		,Scheduled7DaysAvg
		,Scheduled8to14DaysAvg
		,Scheduled28DaysAvg
		,Scheduled1DayAgo
		,Scheduled8DaysAgo
		,ScheduledForDeliveryToday
		,ScheduledForDelivery7DaysAgo
		,ScheduledForDelivery1DayAgo
		,ScheduledForDelivery8DaysAgo
		,ScheduledForDeliveryTomorrow
		,ScheduledForDelivery6DaysAgo
		,PhotosNeededPackageReturned
		,OverageAndShortage
		,isnull(OnboardRequired, 0) OnboardRequired
		,isnull(ReturnsNeedingOnboard, 0) ReturnsNeedingOnboard
		,isnull(UnloadRequired, 0) UnloadRequired
		-- added on 2025-08-20 on request of user_b4dde3 
		,isnull(AdditionalLaborNeeded, 0)  AdditionalLaborNeeded
		,isnull(AlternateProviders, 0)  AlternateProviders
		,isnull(DamagedFreight, 0)  DamagedFreight
		,isnull(DispositionNeeded, 0)  DispositionNeeded
		,isnull(HoldFreight, 0)  HoldFreight
		,isnull(RateApproval, 0)  RateApproval
		,isnull(WorkflowIssues, 0)  WorkflowIssues
	INTO #tagnet_Temp_DoiReport
	FROM tagnext_SPNDoiReportSnapshots
	WHERE 1=1
	AND CurrentDate = @EndDate

	PRINT 'Gathered data'


	DECLARE @spnServiceProvider VARCHAR(10)
	DECLARE @idpServiceProvider VARCHAR(10)

	DECLARE @sumDeliverableOrders INT 
	DECLARE @sumNotDeliverableOrders INT 
	DECLARE @sumOpenOrders INT 
	DECLARE @sumResourcesNeeded INT 
	DECLARE @sumPodsNeeded INT
	DECLARE @sumPhotosNeeded INT 
	DECLARE @sumDockSearch INT
	DECLARE @sumDelivered2DaysAgo INT 
	DECLARE @sumDelivered7DaysAvg DECIMAL(15, 2)
	DECLARE @sumDelivered8to14DaysAvg DECIMAL(15, 2) 
	DECLARE @sumDelivered28DaysAvg DECIMAL(15, 2) 
	DECLARE @sumReceived7DaysAvg DECIMAL(15, 2)
	DECLARE @sumReceivedd8to14DaysAvg DECIMAL(15, 2) 
	DECLARE @sumReceived28DaysAvg DECIMAL(15, 2) 
	DECLARE @sumScheduled7DaysAvg DECIMAL(15,2)
	DECLARE @sumScheduled8to14DaysAvg DECIMAL(15,2)
	DECLARE @sumScheduled28DaysAvg DECIMAL(15,2)
	DECLARE @sumScheduled1DayAgo int
	DECLARE @sumScheduled8DaysAgo int 
	DECLARE @sumScheduledForDeliveryToday int 
	DECLARE @sumScheduledForDelivery7DaysAgo int
	DECLARE @sumScheduledForDelivery1DayAgo int
	DECLARE @sumScheduledForDelivery8DaysAgo int 
	DECLARE @sumScheduledForDeliveryTomorrow int
	DECLARE @sumScheduledForDelivery6DaysAgo int
	DECLARE @sumPhotosNeededPackageReturned int
	DECLARE @sumOverageAndShortage int
	DECLARE @sumOnboardRequired int
	DECLARE @sumReturnsNeedingOnboard int
	DECLARE @sumUnloadRequired int
	-- added on 2025-08-20 on request of user_b4dde3 
	DECLARE @sumAdditionalLaborNeeded int
	DECLARE @sumAlternateProviders int
	DECLARE @sumDamagedFreight int
	DECLARE @sumDispositionNeeded int
	DECLARE @sumHoldFreight int
	DECLARE @sumRateApproval int
	DECLARE @sumWorkflowIssues int
	
	SELECT ServiceProviderID, IsIDP, MasterSPCode
	INTO #tagnet_Temp_IdpServiceProviders
	FROM dbo.tagnet_AppointmentSPN_ServiceProviders
	WHERE IsIDP = 1
	AND MasterSPCode IS NOT null
	AND RTRIM(LTRIM(MasterSPCode)) NOT IN ('')

	PRINT 'Gathered IDP SPs'

	/*IDP SPs need to report to the main SPN sp. Example; TX099 will show numbers for TX500, TX501, TX502.*/
	WHILE EXISTS(SELECT TOP 1 1 FROM #tagnet_Temp_IdpServiceProviders)
	BEGIN 
		
		/*Clearing variable*/
		SELECT @spnServiceProvider = NULL
			 , @idpServiceProvider = NULL 
		     , @sumDeliverableOrders = 0
			 , @sumDelivered7DaysAvg = 0
			 , @sumOpenOrders = 0
			 , @sumReceived7DaysAvg = 0
			 , @sumReceivedd8to14DaysAvg = 0
			 , @sumDelivered8to14DaysAvg = 0
			 , @sumReceived28DaysAvg = 0
			 , @sumDelivered28DaysAvg = 0
			 , @sumDockSearch = 0
		SELECT TOP 1
				 @idpServiceProvider = ServiceProviderID
				,@spnServiceProvider = MasterSPCode
		FROM #tagnet_Temp_IdpServiceProviders
		ORDER BY ServiceProviderID

		PRINT 'SPN Service Provider ' + @spnServiceProvider + ' IDP Service Provider ' + @idpServiceProvider


		SELECT @sumDeliverableOrders = ISNULL(SUM(DeliverableOrders),0)
			 , @sumNotDeliverableOrders = ISNULL(SUM(NotDeliverableOrders), 0)
			 , @sumOpenOrders = ISNULL(SUM(OpenOrders), 0)
			 , @sumResourcesNeeded = ISNULL(SUM(ResourcesNeeded), 0)
			 , @sumPodsNeeded = ISNULL(SUM(PodsNeeded), 0)
			 , @sumPhotosNeeded = ISNULL(SUM(PhotosNeeded), 0)
			 , @sumDockSearch = ISNULL(SUM(DockSearch), 0)
			 , @sumDelivered2DaysAgo = ISNULL(SUM(Delivered2DaysAgo), 0)
			 , @sumDelivered7DaysAvg = ISNULL(SUM(Delivered7DaysAvg), 0)
			 , @sumDelivered8to14DaysAvg = ISNULL(SUM(Delivered8to14DaysAvg), 0)
			 , @sumDelivered28DaysAvg = ISNULL(SUM(Delivered28DaysAvg), 0)
			 , @sumReceived7DaysAvg = ISNULL(SUM(Received7DaysAvg), 0)
			 , @sumReceivedd8to14DaysAvg = ISNULL(SUM(Receivedd8to14DaysAvg), 0)
			 , @sumReceived28DaysAvg = ISNULL(SUM(Received28DaysAvg), 0)
			 , @sumScheduled7DaysAvg = ISNULL(SUM(Scheduled7DaysAvg), 0)
			 , @sumScheduled8to14DaysAvg = ISNULL(SUM(Scheduled8to14DaysAvg), 0)
			 , @sumScheduled28DaysAvg = ISNULL(SUM(Scheduled28DaysAvg), 0)
			 , @sumScheduled1DayAgo = ISNULL(SUM(Scheduled1DayAgo), 0)
			 , @sumScheduled8DaysAgo = ISNULL(SUM(Scheduled8DaysAgo), 0)
			 , @sumScheduledForDeliveryToday = ISNULL(SUM(ScheduledForDeliveryToday) ,0)
			 , @sumScheduledForDelivery7DaysAgo = ISNULL(SUM(ScheduledForDelivery7DaysAgo), 0)
			 , @sumScheduledForDelivery1DayAgo = ISNULL(SUM(ScheduledForDelivery1DayAgo), 0)
			 , @sumScheduledForDelivery8DaysAgo = ISNULL(SUM(ScheduledForDelivery8DaysAgo), 0)
			 , @sumScheduledForDeliveryTomorrow = ISNULL(SUM(ScheduledForDeliveryTomorrow), 0)
			 , @sumScheduledForDelivery6DaysAgo = ISNULL(SUM(ScheduledForDelivery6DaysAgo), 0)
			 , @sumPhotosNeededPackageReturned = ISNULL(SUM(PhotosNeededPackageReturned), 0)
			 , @sumOverageAndShortage = ISNULL(SUM(OverageAndShortage), 0)
			 , @sumOnboardRequired = ISNULL(SUM(OnboardRequired), 0)
			 , @sumReturnsNeedingOnboard = ISNULL(SUM(ReturnsNeedingOnboard), 0)
			 , @sumUnloadRequired = ISNULL(SUM(UnloadRequired), 0)
			 	-- added on 2025-08-20 on request of user_b4dde3 
			 , @sumAdditionalLaborNeeded = ISNULL(SUM(AdditionalLaborNeeded), 0)
			 , @sumAlternateProviders = ISNULL(SUM(AlternateProviders), 0)
			 , @sumDamagedFreight = ISNULL(SUM(DamagedFreight), 0)
			 , @sumDispositionNeeded = ISNULL(SUM(DispositionNeeded), 0)
			 , @sumHoldFreight = ISNULL(SUM(HoldFreight), 0)
			 , @sumRateApproval = ISNULL(SUM(RateApproval), 0)
			 , @sumWorkflowIssues = ISNULL(SUM(WorkflowIssues), 0)
		FROM #tagnet_Temp_DoiReport tdoi
		     JOIN #tagnet_Temp_IdpServiceProviders tidp ON tidp.ServiceProviderID = tdoi.ServiceProviderID
		WHERE tidp.MasterSPCode = @spnServiceProvider
		      AND tidp.ServiceProviderID = @idpServiceProvider

		--PRINT '@sumDeliverableOrders ' + CONVERT(VARCHAR(50), @sumDeliverableOrders)
		--PRINT '@sumDelivered7DaysAvg ' + CONVERT(VARCHAR(50), @sumDelivered7DaysAvg)
		--PRINT '@sumOpenOrders ' + CONVERT(VARCHAR(50), @sumOpenOrders)
		--PRINT '@sumReceivedd8to14DaysAvg ' + CONVERT(VARCHAR(50), @sumReceivedd8to14DaysAvg)
		--PRINT '@sumDelivered8to14DaysAvg ' + CONVERT(VARCHAR(50), @sumDelivered8to14DaysAvg)
		--PRINT '@sumReceived28DaysAvg ' + CONVERT(VARCHAR(50), @sumReceived28DaysAvg)
		--PRINT '@sumDelivered28DaysAvg ' + CONVERT(VARCHAR(50), @sumDelivered28DaysAvg)

		PRINT '@sumDeliverableOrders ' + CONVERT(VARCHAR(50), @sumDeliverableOrders)
		PRINT '@sumNotDeliverableOrders ' + CONVERT(VARCHAR(50), @sumNotDeliverableOrders)
		PRINT '@sumOpenOrders ' + CONVERT(VARCHAR(50), @sumOpenOrders)
		PRINT '@sumResourcesNeeded ' + CONVERT(VARCHAR(50), @sumResourcesNeeded)
		PRINT '@sumPodsNeeded ' + CONVERT(VARCHAR(50), @sumPodsNeeded)
		PRINT '@sumPhotosNeeded ' + CONVERT(VARCHAR(50), @sumPhotosNeeded)
		PRINT '@sumDockSearch ' + CONVERT(VARCHAR(50), @sumDockSearch)
		PRINT '@sumDelivered2DaysAgo ' + CONVERT(VARCHAR(50), @sumDelivered2DaysAgo)
		PRINT '@sumDelivered7DaysAvg ' + CONVERT(VARCHAR(50), @sumDelivered7DaysAvg)
		PRINT '@sumDelivered8to14DaysAvg ' + CONVERT(VARCHAR(50), @sumDelivered8to14DaysAvg)
		PRINT '@sumDelivered28DaysAvg ' + CONVERT(VARCHAR(50), @sumDelivered28DaysAvg)
		PRINT '@sumReceived7DaysAvg ' + CONVERT(VARCHAR(50), @sumReceived7DaysAvg)
		PRINT '@sumReceivedd8to14DaysAvg ' + CONVERT(VARCHAR(50), @sumReceivedd8to14DaysAvg)
		PRINT '@sumReceived28DaysAvg ' + CONVERT(VARCHAR(50), @sumReceived28DaysAvg)
		PRINT '@sumScheduled7DaysAvg ' + CONVERT(VARCHAR(50), @sumScheduled7DaysAvg)
		PRINT '@sumScheduled8to14DaysAvg ' + CONVERT(VARCHAR(50), @sumScheduled8to14DaysAvg)
		PRINT '@sumScheduled28DaysAvg ' + CONVERT(VARCHAR(50), @sumScheduled28DaysAvg)
		PRINT '@sumScheduled1DayAgo ' + CONVERT(VARCHAR(50), @sumScheduled1DayAgo)
		PRINT '@sumScheduled8DaysAgo ' + CONVERT(VARCHAR(50), @sumScheduled8DaysAgo)
		PRINT '@sumScheduledForDeliveryToday ' + CONVERT(VARCHAR(50), @sumScheduledForDeliveryToday)
		PRINT '@sumScheduledForDelivery7DaysAgo ' + CONVERT(VARCHAR(50), @sumScheduledForDelivery7DaysAgo)
		PRINT '@sumScheduledForDelivery1DayAgo ' + CONVERT(VARCHAR(50), @sumScheduledForDelivery1DayAgo)
		PRINT '@sumScheduledForDelivery8DaysAgo ' + CONVERT(VARCHAR(50), @sumScheduledForDelivery8DaysAgo)
		PRINT '@sumScheduledForDeliveryTomorrow ' + CONVERT(VARCHAR(50), @sumScheduledForDeliveryTomorrow)
		PRINT '@sumScheduledForDelivery6DaysAgo ' + CONVERT(VARCHAR(50), @sumScheduledForDelivery6DaysAgo)
		PRINT '@sumPhotosNeededPackageReturned ' + CONVERT(VARCHAR(50), @sumPhotosNeededPackageReturned)
		PRINT '@sumOverageAndShortage ' + CONVERT(VARCHAR(50), @sumOverageAndShortage)
		PRINT '@sumOnboardRequired ' + CONVERT(VARCHAR(50), @sumOnboardRequired)
		PRINT '@sumReturnsNeedingOnboard ' + CONVERT(VARCHAR(50), @sumReturnsNeedingOnboard)
		PRINT '@sumUnloadRequired ' + CONVERT(VARCHAR(50), @sumUnloadRequired)
		-- added on 2025-08-20 on request of user_b4dde3 
		PRINT '@sumAdditionalLaborNeeded ' + CONVERT(VARCHAR(50), @sumAdditionalLaborNeeded)
		PRINT '@sumAlternateProviders ' + CONVERT(VARCHAR(50), @sumAlternateProviders)
		PRINT '@sumDamagedFreight ' + CONVERT(VARCHAR(50), @sumDamagedFreight)
		PRINT '@sumDispositionNeeded ' + CONVERT(VARCHAR(50), @sumDispositionNeeded)
		PRINT '@sumHoldFreight ' + CONVERT(VARCHAR(50), @sumHoldFreight)
		PRINT '@sumRateApproval ' + CONVERT(VARCHAR(50), @sumRateApproval)
		PRINT '@sumWorkflowIssues ' + CONVERT(VARCHAR(50), @sumWorkflowIssues)

		--SELECT *
		--FROM #tagnet_Temp_DoiReport tdoi
		--     JOIN #tagnet_Temp_IdpServiceProviders tidp ON tidp.ServiceProviderID = tdoi.ServiceProviderID
		--WHERE tidp.MasterSPCode = @spnServiceProvider

		--UPDATE #tagnet_Temp_DoiReport
		--SET   DeliverableOrders = DeliverableOrders + @sumDeliverableOrders
		--	, OpenOrders = OpenOrders + @sumOpenOrders
		--	, Delivered7DaysAvg = Delivered7DaysAvg + @sumDelivered7DaysAvg
		--	, Received7DaysAvg = Received7DaysAvg + @sumReceived7DaysAvg
		--	, Receivedd8to14DaysAvg = Receivedd8to14DaysAvg + @sumReceivedd8to14DaysAvg
		--	, Delivered8to14DaysAvg = Delivered8to14DaysAvg + @sumDelivered8to14DaysAvg
		--	, Received28DaysAvg = Received28DaysAvg + @sumReceived28DaysAvg
		--	, Delivered28DaysAvg = Delivered28DaysAvg + @sumDelivered28DaysAvg
		--WHERE ServiceProviderID = @spnServiceProvider

		UPDATE #tagnet_Temp_DoiReport
		SET DeliverableOrders += @sumDeliverableOrders
		  , NotDeliverableOrders += @sumNotDeliverableOrders
		  , OpenOrders += @sumOpenOrders
		  --, ResourcesNeeded += @sumResourcesNeeded   <== Excluding count by order state. IDP and SPN legs will have an order  with the same state id
		  --, PodsNeeded += @sumPodsNeeded
		  --, PhotosNeeded += @sumPhotosNeeded
		  --, DockSearch += @sumDockSearch
		  , Delivered2DaysAgo += @sumDelivered2DaysAgo
		  , Delivered7DaysAvg += @sumDelivered7DaysAvg
		  , Delivered8to14DaysAvg += @sumDelivered8to14DaysAvg
		  , Delivered28DaysAvg += @sumDelivered28DaysAvg
		  , Received7DaysAvg += @sumReceived7DaysAvg
		  , Receivedd8to14DaysAvg += @sumReceivedd8to14DaysAvg
		  , Received28DaysAvg += @sumReceived28DaysAvg
		  , Scheduled7DaysAvg += @sumScheduled7DaysAvg
		  , Scheduled8to14DaysAvg += @sumScheduled8to14DaysAvg
		  , Scheduled28DaysAvg += @sumScheduled28DaysAvg
		  , Scheduled1DayAgo += @sumScheduled1DayAgo
		  , Scheduled8DaysAgo += @sumScheduled8DaysAgo
		  , ScheduledForDeliveryToday += @sumScheduledForDeliveryToday
		  , ScheduledForDelivery7DaysAgo += @sumScheduledForDelivery7DaysAgo
		  , ScheduledForDelivery1DayAgo += @sumScheduledForDelivery1DayAgo
		  , ScheduledForDelivery8DaysAgo += @sumScheduledForDelivery8DaysAgo
		  , ScheduledForDeliveryTomorrow += @sumScheduledForDeliveryTomorrow
		  , ScheduledForDelivery6DaysAgo += @sumScheduledForDelivery6DaysAgo
		  --, PhotosNeededPackageReturned += @sumPhotosNeededPackageReturned <== Excluding count by order state. IDP and SPN legs will have an order  with the same state id
		  --, OverageAndShortage += @sumOverageAndShortage
		  --, OnboardRequired += @sumOnboardRequired
		  --, ReturnsNeedingOnboard += @sumReturnsNeedingOnboard
		  --, UnloadRequired += @sumUnloadRequired
		WHERE ServiceProviderID = @spnServiceProvider
		 

		/*Deleting from IDP table to avoid a reprocess*/
		DELETE FROM #tagnet_Temp_IdpServiceProviders
		WHERE ServiceProviderID = @idpServiceProvider
		AND MasterSPCode = @spnServiceProvider

		/*Deleting IDP SP from the DOI to avoid a total miscalculation*/
		DELETE FROM #tagnet_Temp_DoiReport
		WHERE ServiceProviderID = @idpServiceProvider
		
	END
    

	
	INSERT INTO #tagnet_Temp_IdpServiceProviders
	SELECT ServiceProviderID, IsIDP, MasterSPCode
	FROM dbo.tagnet_AppointmentSPN_ServiceProviders
	WHERE IsIDP = 1
	AND MasterSPCode IS NOT null
	AND RTRIM(LTRIM(MasterSPCode)) NOT IN ('')

	/* Recalculating "calculated" fields now that we have collapsed all IDP SPs numbers into the SPN SP */
	WHILE EXISTS(SELECT TOP 1 1 FROM #tagnet_Temp_IdpServiceProviders)
	BEGIN 

		/*Clearing variable*/
		SELECT @spnServiceProvider = NULL
			 , @idpServiceProvider = NULL 

		SELECT TOP 1
				 @idpServiceProvider = ServiceProviderID
				,@spnServiceProvider = MasterSPCode
		FROM #tagnet_Temp_IdpServiceProviders
		ORDER BY ServiceProviderID

		PRINT 'SPN/Master Service Provider ' + @spnServiceProvider + ' IDP Service Provider ' + @idpServiceProvider

		UPDATE #tagnet_Temp_DoiReport
		SET DaysOnHand = ROUND(CAST ((CASE 
											WHEN Delivered7DaysAvg = 0 THEN 0
											ELSE (DeliverableOrders * 1.00/ Delivered7DaysAvg)
									  END) AS decimal (5,2)),2)
		  , OpenOrdersPercent = ROUND(CAST ((CASE 
												WHEN DeliverableOrders = 0 THEN 0
												ELSE (OpenOrders * 100.00/ DeliverableOrders)
											 END) AS decimal (5,2)),2)
		  , OpenUnscheduled = DeliverableOrders - OpenOrders 
		  --, NetFlowLast7Days = (Received7DaysAvg - Delivered7DaysAvg) <== Excluding Recalculation. IDP and SPN legs will have an order  with the same state id
		  --, NetFlowPriorWeek = (Receivedd8to14DaysAvg - Delivered8to14DaysAvg) 
		  --, NetFlowLastMonth = (Received28DaysAvg - Delivered28DaysAvg) 
		WHERE ServiceProviderID = @spnServiceProvider


		DELETE FROM #tagnet_Temp_IdpServiceProviders
		WHERE MasterSPCode = @spnServiceProvider

	END


	DELETE FROM #tagnet_Temp_DoiReport
	WHERE ServiceProviderID NOT IN (
		SELECT ServiceProviderID
		FROM dbo.tagnet_AppointmentSPN_ServiceProviders
		WHERE ISNULL(IsActiveDoi, 0) = 1
	)


	/*Addint total row*/
	DECLARE @NewGuid UNIQUEIDENTIFIER
	DECLARE @DateTimeAdded DATETIME
	DECLARE @CurrentDate DATE
	DECLARE @ServiceProviderTotal NVARCHAR(20)

	SELECT @NewGuid = NEWID(), @DateTimeAdded = DATEADD(SECOND, -1, DATEADD(DAY, 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME))), @CurrentDate = CAST(GETDATE() AS DATE), @ServiceProviderTotal = 'TOTAL'

	PRINT 'Start inserting data'
	INSERT INTO #tagnet_Temp_DoiReport
	(
		DoiReportSnapshotId
		,DatetimeAdded
		,CurrentDate
		,ServiceProviderID
		,DaysOnHand
		,DaysOnHandExt
		,DeliverableOrders
		,NotDeliverableOrders
		,OpenOrders
		,OpenOrdersPercent
		,OpenUnscheduled
		,ResourcesNeeded
		,PodsNeeded
		,PhotosNeeded
		,DockSearch
		,Delivered2DaysAgo
		,Delivered7DaysAvg
		,Delivered8to14DaysAvg
		,Delivered28DaysAvg
		,Received7DaysAvg
		,Receivedd8to14DaysAvg
		,Received28DaysAvg
		,NetFlowLast7Days
		,NetFlowPriorWeek
		,NetFlowLastMonth
		,Scheduled7DaysAvg
		,Scheduled8to14DaysAvg
		,Scheduled28DaysAvg
		,Scheduled1DayAgo
		,Scheduled8DaysAgo
		,ScheduledForDeliveryToday
		,ScheduledForDelivery7DaysAgo
		,ScheduledForDelivery1DayAgo
		,ScheduledForDelivery8DaysAgo
		,ScheduledForDeliveryTomorrow
		,ScheduledForDelivery6DaysAgo
		,PhotosNeededPackageReturned
		,OverageAndShortage
		,OnboardRequired
		,ReturnsNeedingOnboard
		,UnloadRequired
		-- added on 2025-08-20 on request of user_b4dde3 
		,AdditionalLaborNeeded
		,AlternateProviders
		,DamagedFreight
		,DispositionNeeded
		,HoldFreight
		,RateApproval
		,WorkflowIssues
	)
	SELECT @NewGuid    -- DoiReportSnapshotId - uniqueidentifier
		,@DateTimeAdded  -- DatetimeAdded - datetime
		,@CurrentDate  -- CurrentDate - date
		,@ServiceProviderTotal      -- ServiceProviderID - varchar(5)
		,0    -- DaysOnHand - decimal(5, 2) ****************************************************
		,ISNULL(SUM(DaysOnHandExt),0)    -- DaysOnHandExt - decimal(5, 2)
		,ISNULL(SUM(DeliverableOrders),0)       -- DeliverableOrders - int
		,ISNULL(SUM(NotDeliverableOrders),0)       -- NotDeliverableOrders - int
		,ISNULL(SUM(OpenOrders),0)       -- OpenOrders - int 
		,0    -- OpenOrdersPercent - decimal(5, 2)********************************************
		,ISNULL(SUM(OpenUnscheduled),0)       -- OpenUnscheduled - int
		,ISNULL(SUM(ResourcesNeeded),0)       -- ResourcesNeeded - int
		,ISNULL(SUM(PodsNeeded),0)       -- PodsNeeded - int
		,ISNULL(SUM(PhotosNeeded),0)       -- PhotosNeeded - int
		,ISNULL(SUM(DockSearch),0)      -- DockSearch - int
		,ISNULL(SUM(Delivered2DaysAgo),0)       -- Delivered2DaysAgo - int
		,ISNULL(SUM(Delivered7DaysAvg),0)    -- Delivered7DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Delivered8to14DaysAvg),0)    -- Delivered8to14DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Delivered28DaysAvg),0)    -- Delivered28DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Received7DaysAvg),0)    -- Received7DaysAvg - decimal(15, 2)
		,ISNULL(SUM(Receivedd8to14DaysAvg),0)    -- Receivedd8to14DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Received28DaysAvg),0)    -- Received28DaysAvg - decimal(5, 2)
		,ISNULL(SUM(NetFlowLast7Days),0)    -- NetFlowLast7Days - decimal(6, 2)
		,ISNULL(SUM(NetFlowPriorWeek),0)    -- NetFlowPriorWeek - decimal(6, 2)
		,ISNULL(SUM(NetFlowLastMonth),0)    -- NetFlowLastMonth - decimal(6, 2)
		,ISNULL(SUM(Scheduled7DaysAvg),0)    -- Scheduled7DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Scheduled8to14DaysAvg),0)    -- Scheduled8to14DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Scheduled28DaysAvg),0)    -- Scheduled28DaysAvg - decimal(5, 2)
		,ISNULL(SUM(Scheduled1DayAgo),0)  -- int
		,ISNULL(SUM(Scheduled8DaysAgo),0)  -- int
		,ISNULL(SUM(ScheduledForDeliveryToday),0)  -- int
		,ISNULL(SUM(ScheduledForDelivery7DaysAgo),0)  -- int
		,ISNULL(SUM(ScheduledForDelivery1DayAgo),0)  -- int
		,ISNULL(SUM(ScheduledForDelivery8DaysAgo),0)  -- int
		,ISNULL(SUM(ScheduledForDeliveryTomorrow),0)  -- int
		,ISNULL(SUM(ScheduledForDelivery6DaysAgo),0)  -- int
		,ISNULL(SUM(PhotosNeededPackageReturned),0)  -- int
		,ISNULL(SUM(OverageAndShortage),0) -- int
		,ISNULL(SUM(ISNULL(OnboardRequired, 0)), 0)
		,ISNULL(SUM(ISNULL(ReturnsNeedingOnboard, 0)), 0)
		,ISNULL(SUM(ISNULL(UnloadRequired, 0)), 0)
		-- added on 2025-08-20 on request of user_b4dde3 
		,ISNULL(SUM(ISNULL(AdditionalLaborNeeded , 0)), 0)
		,ISNULL(SUM(ISNULL(AlternateProviders    , 0)), 0)
		,ISNULL(SUM(ISNULL(DamagedFreight        , 0)), 0)
		,ISNULL(SUM(ISNULL(DispositionNeeded     , 0)), 0)
		,ISNULL(SUM(ISNULL(HoldFreight           , 0)), 0)
		,ISNULL(SUM(ISNULL(RateApproval          , 0)), 0)
		,ISNULL(SUM(ISNULL(WorkflowIssues        , 0)), 0)
	FROM #tagnet_Temp_DoiReport
	--WHERE CurrentDate = @DoiSnpashotDate


	PRINT 'Done inserting data'

	--UPDATE #tagnet_Temp_DoiReport
	--SET DaysOnHand = CASE WHEN Delivered2DaysAgo = 0 THEN 0
	--                      ELSE (DeliverableOrders/Delivered2DaysAgo)
	--				 END,
	--	OpenOrdersPercent = CASE WHEN DeliverableOrders = 0 THEN 0
	--							ELSE (OpenUnscheduled/DeliverableOrders)
	--						END 
	UPDATE #tagnet_Temp_DoiReport
	SET DaysOnHand = CASE WHEN Delivered7DaysAvg = 0 THEN 0
						  ELSE (DeliverableOrders*1.00/Delivered7DaysAvg)
					 END,
		OpenOrdersPercent = CASE WHEN DeliverableOrders = 0 THEN 0
								ELSE (1-(OpenUnscheduled*1.00/DeliverableOrders)) * 100.00
							END 
	WHERE DoiReportSnapshotId = @NewGuid

	PRINT 'Update completed'


	SELECT * 
	FROM #tagnet_Temp_DoiReport
	ORDER BY DatetimeAdded, ServiceProviderID


	DROP TABLE #tagnet_Temp_DoiReport

	DROP TABLE #tagnet_Temp_IdpServiceProviders

END 
GO

