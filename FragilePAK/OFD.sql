USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[tagnet_AppointmentSPN_OutForDeliveryReportByDateAndSP]    Script Date: 6/11/2025 1:02:59 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

/*
* 2021-02-02: Update to Movement/Note window to look 3 days prior (from 1)
*			  Update to Date Range to look 1 day into the future - Allows to see scans from today for tomorrows EventResourceDate
* 2021-02-24: Update to only grab orders that have an RE code on or before the event resource date (fixes issues where not all pieces are at final mile)
* 2021-06-15: Updaye to reference 3 days into the future (from 1) so that scans on friday/weekend can be referenced
* 2023-06-20: Update to add orders where qty onboarded != OFD scanned to PieceBehind (fix missing pros on far right col)
* 2023-08-07: When grabbing @Orders only grabbing QTY Onboarded from ItemID == 1, avoid order edits and multiple qty onboarded #'s
* 2024-05-31: Update reference to 5 Days (from 3)
*/
CREATE PROCEDURE [dbo].[tagnet_AppointmentSPN_OutForDeliveryReportByDateAndSP] --'MIDWEST', '2025-01-11', '2025-01-14' --'UT002', '2022-04-01', '2022-04-13' --'2020-12-01', '2020-12-01'
    @ServiceProviderID varchar(15), -- expanded to acount for regions
    @StartDate DATE = NULL,
    @EndDate DATE = NULL
AS   
SET NOCOUNT ON; 

	DECLARE @Master table (
		ServiceProviderID varchar(5),
		EventResourceDate date,
		ExpectedItems int,
		ScannedItems int,
		OrdersMissingItems varchar(max)
	)

	DECLARE @Orders Table (
		PartnerPrimaryOrderID varchar(25),
		QuantityOnboarded int,
		EventResourceDate date
	)

	DECLARE @ScannedItems Table (
		MovementItem varchar(10),
		PartnerPrimaryOrderID varchar(25)
	)

	DECLARE @PieceBehind table (
		PartnerPrimaryOrderID varchar(25)
	)

	DECLARE @ServiceProvidersWithMaster Table (
		ServiceProviderID varchar(5),
		MasterSPCode varchar(5)
	)

	DECLARE @AllSPs table (
			PK int IDENTITY(1,1),
			ServiceProviderID varchar(5)
		)

	INSERT INTO @ServiceProvidersWithMaster
	SELECT
		ServiceProviderID,
		MasterSPCode
	FROM tagnet_AppointmentSPN_ServiceProviders 
	WHERE MasterSPCode IS NOT NULL
	AND MasterSPCode <> ''
	AND MasterSPCode NOT IN (
		SELECT MasterSPCode 
		FROM [dbo].[tagnet_AppointmentSPN_OutForDelivery_ReportOverride]
		WHERE [OverrideType] = 'exclude'
	)

	IF(@ServiceProviderID = 'ALL')
	BEGIN


		INSERT INTO @AllSPs
		EXEC [dbo].[tagent_APPointmentSPN_GetAllActiveSPs]

		INSERT INTO @ServiceProvidersWithMaster 
		SELECT ServiceProviderID, ServiceProviderID FROM @AllSPs

	END
	ELSE IF(@ServiceProviderID IN ('Midwest', 'Northeast', 'South Central', 'Southeast', 'West'))
	BEGIN
		PRINT 'ZONE Lookup' 

		INSERT INTO @AllSPs
		SELECT ServiceProviderID 
		FROM tagnet_AppointmentSPN_ServiceProviders 
		WHERE ManagementGroup = @ServiceProviderID

		INSERT INTO @ServiceProvidersWithMaster 
		SELECT ServiceProviderID, ServiceProviderID FROM @AllSPs

	END
	ELSE
	BEGIN

		INSERT INTO @ServiceProvidersWithMaster (
			ServiceProviderID,
			MasterSPCode
		) VALUES (
			@ServiceProviderID,
			@ServiceProviderID
		)

	END


	-- Set Start date - cannot be before 2020-11-19 (beginning of OFD) - default to 30 day window
IF(@StartDate IS NULL OR @StartDate <= '2020-11-19')
BEGIN 
	--PRINT 'START IS NULL'
	SET @StartDate = DATEADD(DAY, -10, GETDATE())

END

-- Set End Date - cannot exist in future 
IF(@EndDate IS NULL OR @EndDate > DATEADD(DAY, 1, GETDATE()))
BEGIN 
	--PRINT 'END IS NULL'
	SET @EndDate = DATEADD(DAY, 5, GETDATE())
END

DECLARE @Datediff int
SET @DateDiff = DATEDIFF(DAY, @StartDate, @EndDate)

DECLARE @Dates TABLE (
	PK int IDENTITY(1,1),
	SearchDate date
)

-- Populate each date to search for
WHILE @StartDate <= @EndDate
BEGIN 
	--PRINT 'START DATE ' + CAST(@StartDate as varchar)
	Insert INTO @Dates 
	SELECT @StartDate
	SET @Datediff = @DateDiff - 1
	SET @StartDate = DATEADD(DAY, -@Datediff, @EndDate)
END

-- Date variable for each iteration search
DECLARE @SearchDate date

-- Loop through Date range gathering data
DECLARE @Curr int = 1
DECLARE @Max int 
SELECT @Max = MAX(PK) FROM @Dates
WHILE @Curr <= @Max
BEGIN

	SELECT @SearchDate = SearchDate FROM @Dates WHERE PK = @Curr 
	--PRINT @SearchDate

	DECLARE @CurrentServiceProvider varchar(5)
	DECLARE @Curr2 int = 1
	DECLARE @Max2 int

	IF(@ServiceProviderID IN ('ALL', 'Midwest', 'Northeast', 'South Central', 'Southeast', 'West'))
	BEGIN
		SELECT @Max2 = MAX(PK) FROM @AllSPs
	END
	ELSE
	BEGIN
		SELECT @Max2 = 1
	END

	WHILE @Curr2 <= @Max2
	BEGIN

			IF(@ServiceProviderID IN ('ALL', 'Midwest', 'Northeast', 'South Central', 'Southeast', 'West'))
			BEGIN
				SELECT @CurrentServiceProvider = ServiceProviderID FROM @AllSPs WHERE PK = @Curr2
			END
			ELSE
			BEGIN
				SELECT @CurrentServiceProvider = @ServiceProviderID
			END

			-- Get all orders sceduled on the EventResourceDate and grab all expected pieces for each order 
			INSERT INTO @Orders
			SELECT
				distinct oi.PartnerPrimaryOrderID,
				pfi.QuantityOnboarded,
				@SearchDate as [date] 
			FROM tagnet_AppointmentDispatchSPN_OrderInfo oi
			JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi
				ON  pfi.PartnerID = oi.PartnerID
				AND pfi.PartnerPrimaryOrderID = oi.PartnerPrimaryOrderID
				AND pfi.QuantityOnboarded IS NOT NULL
			JOIN tagnet_AppointmentSPN_OrderNotes n
				On oi.PartnerID = n.PartnerID
				AND oi.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
				AND n.NoteCode = 'RE'
				AND CAST(n.NoteDate as date) <= @SearchDate
			WHERE CAST(EventResourceDate as date) = @SearchDate
				AND OrderState != 10
				AND oi.JobType = 'DELIVERY'
				AND oi.ServiceLevel NOT IN ('Will Call')
				AND oi.PartnerID NOT IN (999)
				AND ServiceProviderID IN 
				(
					SELECT ServiceProviderID FROM @ServiceProvidersWithMaster WHERE MasterSPCode = @CurrentServiceProvider
				)
				AND pfi.QuantityOnboarded > 0
				-- AND pfi.ItemID = 1 -- grab Qty Onboarded from item 1 which should be accurate/updated
			GROUP BY oi.PartnerPrimaryOrderID, pfi.QuantityOnboarded

			-- from the pros grabbed, look for all OutForDelivery Scans in MovementEvents
			Insert into @ScannedItems
			SELECT 
				distinct (m.MovementItem),
				PartnerPrimaryOrderID
			FROM tagnet_AppointmentSPN_OrderMovementEvents m
			JOIN tagnet_AppointmentDispatchSPN_OrderInfo o
				ON o.JobRecID = m.JobRecID
			WHERE m.MovementCode = 'OutForDelivery'
			AND MovementFacilityId = @CurrentServiceProvider
			AND PartnerPrimaryOrderID IN ( SELECT PartnerPrimaryOrderID FROM @Orders )
			AND CAST(MovementDate as date) BETWEEN DATEADD(DAY, -5, @SearchDate) AND DATEADD(DAY, 1, @SearchDate)


			-- From the Pros, get all orders with an OrderNote 'PB' and note 'delivery' meaning a piece was intentionally left behind 
			INSERT INTO @PieceBehind
			SELECT distinct PartnerPrimaryOrderID 
			FROM tagnet_AppointmentSPN_OrderNotes 
			WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM @Orders) 
			--AND CAST(NoteDate as Date) >= @SearchDate 
			AND NoteCode = 'PB' 
			AND Note LIKE '%'+@CurrentServiceProvider+'%delivery%'
			AND CAST(NoteDate as date) BETWEEN DATEADD(DAY, -5, @SearchDate) AND DATEADD(DAY, 1, @SearchDate)

			UNION

			-- Orders that do not have out for delivery scan for any items (not just missing OFD item)
			--INSERT INTO @PieceBehind
			SELECT distinct PartnerPrimaryOrderID
			FROM @Orders
			WHERE PartnerPrimaryOrderID NOT IN ( SELECT PartnerPrimaryOrderID FROM @ScannedItems )

			UNION

			-- NEW Fallback - add orders where Qty Onboarded != scan count. (No PB Note Required)
			--INSERT INTO @PieceBehind
			SELECT PartnerPrimaryOrderID 
			FROM @Orders o
			OUTER APPLY (
				SELECT COUNT(MovementItem) as ScanCount 
				FROM @ScannedItems 
				WHERE PartnerPrimaryOrderID = o.PartnerPrimaryOrderID) as sc
			WHERE sc.ScanCount < o.QuantityOnboarded

			-- Insert data gathered into row of Master table
			INSERT INTO @Master
			SELECT
				@CurrentServiceProvider as [ServiceProvider],
				o.EventResourceDate as [EventResourceDate],
				SUM(o.QuantityOnboarded) as [ExpectedItems],
				(SELECT Count(MovementItem) as scannedItems FROM @ScannedItems) as [ScannedItems],
				ISNULL((SELECT STRING_AGG(PartnerPrimaryOrderID,', ') FROM @PieceBehind as [OrdersMissingScans]),'')
			FROM @Orders o
			Group by EventResourceDate

			-- clear tables for next iteration
			DELETE FROM @Orders
			DELETE FROM @PieceBehind
			DELETE FROM @ScannedItems

			SET @Curr2 = @Curr2 + 1

		END -- inner loop



	-- increment date
	SET @Curr = @Curr + 1

END

--SELECT ScannedItems FROM @Master
--SELECT ExpectedItems FROM @Master

-- show all data
SELECT 
	ServiceProviderID,
	EventResourceDate,
	ExpectedItems as [ExpectedItemsOFD],
	ScannedItems as [ScannedItemsOFD],
	CASE
		WHEN ExpectedItems = '0'
		THEN '0'
		ELSE (SELECT CAST((((ROUND( (CAST(ScannedItems as FLOAT) / ExpectedItems), 2 ))) * 100) as varchar)) + '%'
	END as [Percentage],
	OrdersMissingItems as [OrdersWithoutOFDScans]
FROM @Master

GO


