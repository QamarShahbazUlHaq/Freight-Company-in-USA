



USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[tagnext_SPNGenerateDoiSnapshot]    Script Date: 8/18/2025 5:55:45 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create PROC [dbo].[tagnext_SPNGenerateDoiSnapshot]
as
BEGIN 


/**********************VARIABLE DECLARATION***************************/
DECLARE @Today AS DATE;
DECLARE @Now AS DATETIME
DECLARE @TodayEod AS DATETIME
DECLARE @Tomorrow AS DATETIME 
DECLARE @TomorrowEod AS DATETIME
DECLARE @1DayAgo AS DATETIME
DECLARE @2DaysAgo AS DATETIME
DECLARE @6DaysAgo AS DATETIME
DECLARE @7DaysAgo AS DATETIME
DECLARE @8DaysAgo AS DATETIME
DECLARE @14DaysAgo AS DATETIME
DECLARE @28DaysAgo AS DATETIME
CREATE TABLE #DeliveriesInLastMileNotDelivered (
		OrderState INT NULL,
		ServiceProviderID nvarchar(10) NULL,
		SnoozeUntil DATETIME null
)
CREATE TABLE #AnyJobAtDock (
		OrderState INT NULL,
		ServiceProviderID nvarchar(10) NULL,
		JobType NVARCHAR(50) NULL,
		PartnerPrimaryOrderId varchar(30) NULL
)
CREATE TABLE #DeliveredRecently (
		OrderState INT NULL,
		ServiceProviderID nvarchar(10) NULL,
		DeliveryDate datetime NOT null
)
CREATE TABLE #DeliveriesReceived (
		ServiceProviderID nvarchar(10) NULL,
		ReceivedDate datetime NOT null
)
CREATE TABLE #DeliveriesScheduled (
		ServiceProviderID nvarchar(10) NULL,
		UpdatedStatusDate datetime NOT null
)
CREATE TABLE #DeliveriesWithDeliveriesDate (
		ServiceProviderID nvarchar(10) NULL,
		DeliveryDate datetime NOT NULL
)

CREATE INDEX IX_DeliveriesInLastMileNotDelivered_ServiceProviderID ON #DeliveriesInLastMileNotDelivered(ServiceProviderID,OrderState);
CREATE INDEX IX_AnyJobAtDock_ServiceProviderID ON #AnyJobAtDock(ServiceProviderID,OrderState);
CREATE INDEX IX_DeliveredRecently_ServiceProviderID ON #DeliveredRecently(ServiceProviderID,OrderState);
CREATE INDEX IX_DeliveriesReceived_ServiceProviderID ON #DeliveriesReceived(ServiceProviderID);
CREATE INDEX IX_DeliveriesScheduled_ServiceProviderID ON #DeliveriesScheduled(ServiceProviderID);
CREATE INDEX IX_DeliveriesWithDeliveriesDate_ServiceProviderID ON #DeliveriesWithDeliveriesDate(ServiceProviderID);

/**********************VARIABLE INSTANTIATION***************************/


/* Note: This SP is intended to capture values during AM (past midnight, 2 AM for example). 
         If this SP will run prior midnight (11 PM), 
		 each date add in de below valirables needs to be substracted 1.
*/
SELECT @Today = CAST(GETDATE() AS DATE)
      ,@Now = GETDATE()
	  ,@TodayEod = cast(convert(char(8), getdate(), 112) + ' 23:59:59.99' as datetime)
	  ,@Tomorrow = DATEADD(dd, DATEDIFF(dd, 0, @Today), 1)
	  ,@TomorrowEod = cast(convert(char(8), @Tomorrow, 112) + ' 23:59:59.99' as datetime)
	  ,@1DayAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -1)
	  ,@2DaysAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -2)
	  ,@6DaysAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -6)
	  ,@7DaysAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -7)
	  ,@8DaysAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -8)
	  ,@14DaysAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -14)
	  ,@28DaysAgo = DATEADD(dd, DATEDIFF(dd, 0, getdate()), -28);

--SELECT @7DaysAgo, cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  , @8DaysAgo, @14DaysAgo, @28DaysAgo,cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  

--SELECT @TodayEod, @Tomorrow, @TomorrowEod

--Deliveres received in last mile warehouse but have not been delivered yet
INSERT INTO #DeliveriesInLastMileNotDelivered (OrderState, ServiceProviderID, SnoozeUntil)
SELECT o.OrderState, o.ServiceProviderID, o.SnoozeUntil
FROM tagnet_AppointmentSPN_Orders o
CROSS APPLY (SELECT TOP 1 1 ReCode 
             FROM  dbo.tagnet_AppointmentSPN_OrderNotes orn 
			 where o.PartnerID = orn.PartnerID AND o.PartnerPrimaryOrderID = orn.PartnerPrimaryOrderID
			       AND orn.NoteCode = 'RE') ReCode
WHERE 1=1
	  	AND o.PartnerID NOT IN (4, 999)
		AND o.DLActualArrive IS NULL
		AND o.DLActualDepart IS NULL
		AND o.OrderState NOT IN (10)
		AND o.JobType IN ('DELIVERY')
		AND ReCode.ReCode IN (1)


--Any Job at a specific dock
INSERT INTO #AnyJobAtDock (OrderState, ServiceProviderID, JobType, PartnerPrimaryOrderId)
SELECT o.OrderState, o.ServiceProviderID, o.JobType, o.PartnerPrimaryOrderID
FROM tagnet_AppointmentSPN_Orders o
WHERE 1=1
	  AND o.OrderState IN (
							51, --Dock Search
							53, --Photos Needed
							80, --Photos Needed - Packaged Return
							11, --Overage & Shortage
							87, --Onboard Required
							86, --Returns Needing Onboard
							88, --Unload Required
							-- below list added on 2025-08-18 on request for user_b4dde3 request number 9689460603
							110, --Additional Labor Needed
							109, --Alternate Providers
							89, --Damaged Freight
							60, --Disposition Needed
							13, --Hold Freight
							56, --Rate Approval
							72 --Workflow Issues

						)
	  AND o.PartnerID NOT IN (4, 999)


--Deliveries that were delivered in a given time frame
INSERT INTO #DeliveredRecently (OrderState, ServiceProviderID, DeliveryDate )
SELECT o.OrderState, o.ServiceProviderID, ISNULL(o.DLActualArrive,  o.DLActualDepart) DeliveryDate
FROM tagnet_AppointmentSPN_Orders o
WHERE 1=1
	  	AND o.PartnerID NOT IN (4, 999)
		AND o.OrderState IN (5)
		AND ISNULL(o.DLActualArrive,  o.DLActualDepart) BETWEEN @28DaysAgo AND @TodayEod
		AND o.JobType IN ('DELIVERY')

--Deliveries that were Received in a given time frame
INSERT INTO #DeliveriesReceived (ServiceProviderID, ReceivedDate)
SELECT o.ServiceProviderID, ReCode.NoteDate  
FROM  dbo.tagnet_AppointmentSPN_Orders o 
CROSS APPLY (SELECT TOP 1 1 ReCode, orn.NoteDate 
             FROM  dbo.tagnet_AppointmentSPN_OrderNotes orn 
			 where o.PartnerID = orn.PartnerID AND o.PartnerPrimaryOrderID = orn.PartnerPrimaryOrderID
			       AND orn.NoteCode = 'RE'
			 ORDER BY orn.NoteDate) ReCode
WHERE 1=1
	  AND o.PartnerID NOT IN (4, 999)
      AND ReCode.ReCode IN (1)
	  AND o.JobType IN ('DELIVERY')
	  AND ReCode.NoteDate BETWEEN @28DaysAgo AND @TodayEod


--Deliveries that changed to Scheduled in a given time frame. Not considering that have been REd because some of them are scheduled and delivered and NEVER REd
INSERT INTO #DeliveriesScheduled (ServiceProviderID, UpdatedStatusDate)
SELECT o.ServiceProviderID, aud.AuditDate  
FROM dbo.tagnet_AppointmentSPN_Orders o 
JOIN audit.SPNOrders aud ON aud.JobRecId = o.JobRecID
WHERE 1=1
	  AND o.PartnerID NOT IN (4, 999)
	  AND o.JobType IN ('DELIVERY')
	  AND aud.NewOrderStateId = 3
	  AND aud.AuditLogTypeId = 1
	  AND aud.NewOrderStateId NOT IN (aud.PrevOrderStateId)
	  AND aud.AuditDate BETWEEN @28DaysAgo AND @TodayEod

--
INSERT INTO #DeliveriesWithDeliveriesDate (ServiceProviderID, DeliveryDate)
SELECT o.ServiceProviderID, dr.EventDate
FROM dbo.tagnet_AppointmentSPN_Orders o
JOIN dbo.tagnet_AppointmentDispatchSPN_Job2Resource j2r ON j2r.JobRecID = o.JobRecID
JOIN dbo.tagnet_AppointmentDispatchSPN_DailyResources dr ON dr.ResourceID = j2r.ResourceID
WHERE 1=1
      AND o.PartnerID NOT IN (4, 999)
	  AND o.JobType IN ('DELIVERY')
	  AND o.OrderState NOT IN (10)
	  AND dr.EventDate BETWEEN @28DaysAgo AND @TomorrowEod
	  





/**********************RETURN QUERY***************************/

INSERT INTO dbo.tagnext_SPNDoiReportSnapshots
(
    DoiReportSnapshotId,
    DatetimeAdded,
    CurrentDate,
    ServiceProviderID,
    DaysOnHand,
    DaysOnHandExt,
    DeliverableOrders,
    NotDeliverableOrders,
    OpenOrders,
    OpenOrdersPercent,
    OpenUnscheduled,
    ResourcesNeeded,
    PodsNeeded,
    PhotosNeeded,
    DockSearch,
    Delivered2DaysAgo,
    Delivered7DaysAvg,
    Delivered8to14DaysAvg,
    Delivered28DaysAvg,
    Received7DaysAvg,
    Receivedd8to14DaysAvg,
    Received28DaysAvg,
    NetFlowLast7Days,
    NetFlowPriorWeek,
    NetFlowLastMonth,
    Scheduled7DaysAvg,
    Scheduled8to14DaysAvg,
    Scheduled28DaysAvg,
    Scheduled1DayAgo,
    Scheduled8DaysAgo,
    ScheduledForDeliveryToday,
    ScheduledForDelivery7DaysAgo,
    ScheduledForDelivery1DayAgo,
    ScheduledForDelivery8DaysAgo,
    ScheduledForDeliveryTomorrow,
    ScheduledForDelivery6DaysAgo,
	PhotosNeededPackageReturned,
	OverageAndShortage,
	OnboardRequired,
	ReturnsNeedingOnboard,
	UnloadRequired,
	AdditionalLaborNeeded,
	AlternateProviders,
	DamagedFreight,
	DispositionNeeded,
	HoldFreight,
	RateApproval,
	WorkflowIssues
)
SELECT NEWID() DoiReportSnapshotId
       ,@Now
       ,@Today CurrentDate
       /*A*/,sp.ServiceProviderID
	   /*B*/,ROUND(CAST ((CASE WHEN Delivered7DaysAvg.Delivered7DaysAvg = 0 THEN 0
	               else (DeliverableOrders.DeliverableOrders * 1.00/ Delivered7DaysAvg.Delivered7DaysAvg)
	          END) AS decimal (5,2)),2) DaysOnHand
	   /*C*/,ROUND(CAST ((CASE WHEN Delivered7DaysAvg.Delivered7DaysAvg = 0 THEN 0
	               else (NotDeliverableOrders.NotDeliverableOrders * 1.00/ Delivered7DaysAvg.Delivered7DaysAvg)
	          END) AS decimal (5,2)),2) DaysOnHandExt -- not shown anymore
	   /*D*/,DeliverableOrders.DeliverableOrders --no snooze
	   /*E*/,NotDeliverableOrders.NotDeliverableOrders --All Exceptions (include snoozed)
	   /*F*/,OpenOrders.OpenOrders -- no snooze
	   /*G*/,ROUND(CAST ((CASE WHEN DeliverableOrders.DeliverableOrders = 0 THEN 0
	               else (OpenOrders.OpenOrders * 100.00/ DeliverableOrders.DeliverableOrders)
	          END) AS decimal (5,2)),2) OpenOrdersPercent --no snooze***
	   /*H*/,DeliverableOrders.DeliverableOrders - OpenOrders.OpenOrders OpenUnscheduled --no snooze
	   /*I*/,ResourcesNeeded.ResourcesNeeded --no snooze
	   /*J*/,PodsNeeded.PodsNeeded
	   /*K*/,PhotosNeeded.PhotosNeeded
	   /*L*/,DockSearch.DockSearch
	   /*M*/,Delivered2DaysAgo.Delivered2DaysAgo
	   /*N*/,Delivered7DaysAvg.Delivered7DaysAvg
	   /*O*/,Delivered8to14DaysAvg.Delivered8to14DaysAvg
	   /*P*/,Delivered28DaysAvg.Delivered28DaysAvg
	   /*Q*/,Received7DaysAvg.Received7DaysAvg
	   /*R*/,Receivedd8to14DaysAvg.Receivedd8to14DaysAvg
	   /*S*/,Received28DaysAvg.Received28DaysAvg
	   /*T*/,(Received7DaysAvg.Received7DaysAvg - Delivered7DaysAvg.Delivered7DaysAvg) NetFlowLast7Days
	   /*U*/,(Receivedd8to14DaysAvg.Receivedd8to14DaysAvg - Delivered8to14DaysAvg.Delivered8to14DaysAvg) NetFlowPriorWeek
	   /*V*/,(Received28DaysAvg.Received28DaysAvg - Delivered28DaysAvg.Delivered28DaysAvg) NetFlowLastMonth
	   /*W*/,Scheduled7DaysAvg.Scheduled7DaysAvg
	   /*X*/,Scheduled8to14DaysAvg.Scheduled8to14DaysAvg
	   /*Y*/,Scheduled28DaysAvg.Scheduled28DaysAvg
	  /*Z*/,Scheduled1DayAgo.Scheduled1DayAgo
	  /*AA*/,Scheduled8DaysAgo.Scheduled8DaysAgo
	  /*AB*/,ScheduledForDeliveryToday.ScheduledForDeliveryToday
	  /*AC*/,ScheduledForDelivery7DaysAgo.ScheduledForDelivery7DaysAgo
	  /*AD*/,ScheduledForDelivery1DayAgo.ScheduledForDelivery1DayAgo
	  /*AE*/,ScheduledForDelivery8DaysAgo.ScheduledForDelivery8DaysAgo
	  /*AF*/,ScheduledForDeliveryTomorrow.ScheduledForDeliveryTomorrow
	  /*AG*/,ScheduledForDelivery6DaysAgo.ScheduledForDelivery6DaysAgo
			,COALESCE(PhotosNeededPackageReturned.PhotosNeededPackageReturned,0) PhotosNeededPackageReturned
			,COALESCE(OverageAndShortage.OverageAndShortage,0) OverageAndShortage
			,COALESCE(OnboardRequired.OnboardRequired,0) OnboardRequired
			,COALESCE(ReturnsNeedingOnboard.ReturnsNeedingOnboard,0) ReturnsNeedingOnboard
			,COALESCE(UnloadRequired.UnloadRequired,0) UnloadRequired
			--added on 20250820 on request of user_b4dde3 
			,COALESCE(AdditionalLaborNeeded.AdditionalLaborNeeded,0) AdditionalLaborNeeded
			,COALESCE(AlternateProviders.AlternateProviders,0) AlternateProviders
			,COALESCE(DamagedFreight.DamagedFreight,0) DamagedFreight
			,COALESCE(DispositionNeeded.DispositionNeeded,0) DispositionNeeded
			,COALESCE(HoldFreight.HoldFreight,0) HoldFreight
			,COALESCE(RateApproval.RateApproval,0) RateApproval
			,COALESCE(WorkflowIssues.WorkflowIssues,0) WorkflowIssues
FROM dbo.tagnet_AppointmentSPN_ServiceProviders sp
OUTER APPLY (
	SELECT COUNT(1) DeliverableOrders
	FROM #DeliveriesInLastMileNotDelivered o
	WHERE 1=1
	      AND o.OrderState IN (15, 34, 3, 36, 33)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND (o.SnoozeUntil IS NULL OR o.SnoozeUntil < @Now) -- @jcordero	2020-04-14	Added to avoid counting snoozed orders. Many snoozed orders caused by COVID-19
) DeliverableOrders
OUTER APPLY (
	SELECT COUNT(1) NotDeliverableOrders
	FROM #DeliveriesInLastMileNotDelivered o
	WHERE 1=1
	      AND o.OrderState IN (16,
		                       51, 
							   28, 
							   22, 
							   11,
							   53, 
							   12, 
							   32,
							   44,
							   45,
							   46,
							   47)
		  AND sp.ServiceProviderID = o.ServiceProviderID
) NotDeliverableOrders
OUTER APPLY (
	SELECT COUNT(1) OpenOrders
	FROM #DeliveriesInLastMileNotDelivered o
	WHERE 1=1
	      AND o.OrderState IN (34, 33, 3)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND (o.SnoozeUntil IS NULL OR o.SnoozeUntil < @Now) -- @jcordero	2020-04-14	Added to avoid counting snoozed orders. Many snoozed orders caused by COVID-19
) OpenOrders
OUTER APPLY (
	SELECT COUNT(1) ResourcesNeeded
	FROM #DeliveriesInLastMileNotDelivered o
	WHERE 1=1
	      AND o.OrderState IN (36)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND (o.SnoozeUntil IS NULL OR o.SnoozeUntil < @Now) -- @jcordero	2020-04-14	Added to avoid counting snoozed orders. Many snoozed orders caused by COVID-19
) ResourcesNeeded
OUTER APPLY (
	SELECT COUNT(1) PodsNeeded
	FROM #DeliveriesInLastMileNotDelivered o
	WHERE 1=1
	      AND o.OrderState IN (54)
		  AND sp.ServiceProviderID = o.ServiceProviderID
) PodsNeeded
OUTER APPLY (
	SELECT COUNT(1) PhotosNeeded
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (53)
		  AND sp.ServiceProviderID = o.ServiceProviderID
) PhotosNeeded
OUTER APPLY (
	SELECT ISNULL(SUM(Dsl.CountDistinctDate), 0) DockSearch
	FROM #AnyJobAtDock o
		 CROSS APPLY(
				SELECT dsl.PartnerPrimaryOrderID, COUNT(DISTINCT CONVERT(DATE, dsl.CreatedDate)) CountDistinctDate
				FROM dbo.tagnet_DockSearchLog dsl
				WHERE dsl.PartnerPrimaryOrderID = o.PartnerPrimaryOrderID
					  AND o.ServiceProviderID = dsl.Location
					  AND dsl.FoundDate IS NULL 
				GROUP BY dsl.PartnerPrimaryOrderID
		) Dsl
	WHERE 1=1
		  AND o.OrderState IN (
								51 --Dock Search
							)
		  AND sp.ServiceProviderID = o.ServiceProviderID


	--SELECT COUNT(1) DockSearch
	--FROM #AnyJobAtDock o
	--WHERE 1=1
	--      AND o.OrderState IN (51)
	--	  AND sp.ServiceProviderID = o.ServiceProviderID
) DockSearch
OUTER APPLY(
	SELECT COUNT(1) Delivered2DaysAgo
	FROM #DeliveredRecently o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND DeliveryDate BETWEEN @2DaysAgo AND cast(convert(char(8), @2DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)Delivered2DaysAgo
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/5) ) AS decimal (5,2)),2) Delivered7DaysAvg
	FROM #DeliveredRecently o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND DeliveryDate BETWEEN @7DaysAgo and cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Delivered7DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/5) ) AS decimal (5,2)),2) Delivered8to14DaysAvg
	FROM #DeliveredRecently o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND DeliveryDate BETWEEN @14DaysAgo and cast(convert(char(8), @8DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)Delivered8to14DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/20) ) AS decimal (5,2)),2) Delivered28DaysAvg
	FROM #DeliveredRecently o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND DeliveryDate BETWEEN @28DaysAgo and cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Delivered28DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/5) ) AS decimal (5,2)),2) Received7DaysAvg
	FROM #DeliveriesReceived o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND ReceivedDate BETWEEN @7DaysAgo and cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Received7DaysAvg 
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/5) ) AS decimal (5,2)),2) Receivedd8to14DaysAvg
	FROM #DeliveriesReceived o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND ReceivedDate BETWEEN @14DaysAgo and cast(convert(char(8), @8DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)Receivedd8to14DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/20) ) AS decimal (5,2)),2) Received28DaysAvg
	FROM #DeliveriesReceived o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND ReceivedDate BETWEEN @28DaysAgo and cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Received28DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/5) ) AS decimal (5,2)),2) Scheduled7DaysAvg
	FROM #DeliveriesScheduled o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.UpdatedStatusDate BETWEEN @7DaysAgo and cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Scheduled7DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/5) ) AS decimal (5,2)),2) Scheduled8to14DaysAvg
	FROM #DeliveriesScheduled o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.UpdatedStatusDate BETWEEN @14DaysAgo and cast(convert(char(8), @8DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)Scheduled8to14DaysAvg
OUTER APPLY(
	SELECT ROUND(CAST (((((COUNT(1) *1.0))/20) ) AS decimal (5,2)),2) Scheduled28DaysAvg
	FROM #DeliveriesScheduled o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.UpdatedStatusDate BETWEEN @28DaysAgo and cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Scheduled28DaysAvg
OUTER APPLY(
	SELECT COUNT(1) Scheduled1DayAgo
	FROM #DeliveriesScheduled o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.UpdatedStatusDate BETWEEN @1DayAgo AND cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)Scheduled1DayAgo
OUTER APPLY(
	SELECT COUNT(1) Scheduled8DaysAgo
	FROM #DeliveriesScheduled o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.UpdatedStatusDate BETWEEN @8DaysAgo AND cast(convert(char(8), @8DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)Scheduled8DaysAgo
OUTER APPLY(
	SELECT COUNT(1) ScheduledForDeliveryToday
	FROM #DeliveriesWithDeliveriesDate o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.DeliveryDate BETWEEN @Today AND @TodayEod
)ScheduledForDeliveryToday
OUTER APPLY(
	SELECT COUNT(1) ScheduledForDelivery7DaysAgo
	FROM #DeliveriesWithDeliveriesDate o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.DeliveryDate BETWEEN @7DaysAgo AND  cast(convert(char(8), @7DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)ScheduledForDelivery7DaysAgo
OUTER APPLY(
	SELECT COUNT(1) ScheduledForDelivery1DayAgo
	FROM #DeliveriesWithDeliveriesDate o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.DeliveryDate BETWEEN @1DayAgo AND  cast(convert(char(8), @1DayAgo, 112) + ' 23:59:59.99' as datetime)  
)ScheduledForDelivery1DayAgo
OUTER APPLY(
	SELECT COUNT(1) ScheduledForDelivery8DaysAgo
	FROM #DeliveriesWithDeliveriesDate o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.DeliveryDate BETWEEN @8DaysAgo AND  cast(convert(char(8), @8DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)ScheduledForDelivery8DaysAgo
OUTER APPLY(
	SELECT COUNT(1) ScheduledForDeliveryTomorrow
	FROM #DeliveriesWithDeliveriesDate o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.DeliveryDate BETWEEN @Tomorrow AND  @TomorrowEod
)ScheduledForDeliveryTomorrow
OUTER APPLY(
	SELECT COUNT(1) ScheduledForDelivery6DaysAgo
	FROM #DeliveriesWithDeliveriesDate o
	WHERE 1=1
	      AND o.ServiceProviderID = sp.ServiceProviderID
		  AND o.DeliveryDate BETWEEN @6DaysAgo AND  cast(convert(char(8), @6DaysAgo, 112) + ' 23:59:59.99' as datetime)  
)ScheduledForDelivery6DaysAgo
OUTER APPLY (
	SELECT COUNT(1) PhotosNeededPackageReturned
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (80)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'PICKUP'
) PhotosNeededPackageReturned
OUTER APPLY (
	SELECT COUNT(1) OverageAndShortage
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (11)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) OverageAndShortage
OUTER APPLY (
	SELECT COUNT(1) OnboardRequired
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (87)
		  AND sp.ServiceProviderID = o.ServiceProviderID
) OnboardRequired
OUTER APPLY (
	SELECT COUNT(1) ReturnsNeedingOnboard
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (86)
		  AND sp.ServiceProviderID = o.ServiceProviderID
) ReturnsNeedingOnboard
OUTER APPLY (
	SELECT COUNT(1) UnloadRequired
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (88)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) UnloadRequired
-- added on 2025-08-20 on request of user_b4dde3 
OUTER APPLY (
	SELECT COUNT(1) AdditionalLaborNeeded
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (110)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) AdditionalLaborNeeded
OUTER APPLY (
	SELECT COUNT(1) AlternateProviders
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (109)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) AlternateProviders
OUTER APPLY (
	SELECT COUNT(1) DamagedFreight
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (89)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) DamagedFreight
OUTER APPLY (
	SELECT COUNT(1) DispositionNeeded
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (60)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) DispositionNeeded
OUTER APPLY (
	SELECT COUNT(1) HoldFreight
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (13)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) HoldFreight
OUTER APPLY (
	SELECT COUNT(1) RateApproval
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (56)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) RateApproval
OUTER APPLY (
	SELECT COUNT(1) WorkflowIssues
	FROM #AnyJobAtDock o
	WHERE 1=1
	      AND o.OrderState IN (72)
		  AND sp.ServiceProviderID = o.ServiceProviderID
		  AND o.JobType = 'DELIVERY'
) WorkflowIssues;


DROP TABLE #DeliveriesInLastMileNotDelivered;
DROP TABLE #AnyJobAtDock;
DROP TABLE #DeliveredRecently; 
DROP TABLE #DeliveriesReceived; 
DROP TABLE #DeliveriesScheduled; 
DROP TABLE #DeliveriesWithDeliveriesDate; 

end




GO

