USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[sp_T25_Cos_ByDeliveryDate]    Script Date: 6/17/2025 11:38:27 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

REPLACE PROCEDURE [dbo].[zz_T25_Cos_ByDeliveryDate_TestQamar]
    (@StartDate DATETIME, @EndDate DATETIME, @PartnerID INT = NULL)
AS
BEGIN
    SET NOCOUNT ON;

    -----------------------------------------------------------
    -- STEP 1: Preload the base Delivery records (del)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempDel') IS NOT NULL
        DROP TABLE #tempDel;

    ;WITH cteDel AS (
        SELECT
             *,
             ROW_NUMBER() OVER (PARTITION BY PartnerID, PartnerPrimaryOrderID ORDER BY DLActualArrive) AS rn
        FROM tagnet_AppointmentDispatchSPN_OrderInfo
        WHERE JobType = 'DELIVERY'
          AND DLActualArrive BETWEEN @StartDate AND DATEADD(DAY, 1, @EndDate)
          AND (@PartnerID IS NULL OR PartnerID = @PartnerID)
    )
    SELECT *
    INTO #tempDel
    FROM cteDel
    WHERE rn = 1;

    CREATE CLUSTERED INDEX IX_tempDel_Partner ON #tempDel(PartnerID, PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 2: Preload the Partner Order Headers (poh)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempPoh') IS NOT NULL
        DROP TABLE #tempPoh;

    SELECT *
    INTO #tempPoh
    FROM dbo.tagnet_appointmentSPN_PartnerOrderHeaders
    WHERE EXISTS (
        SELECT 1
        FROM #tempDel d
        WHERE d.PartnerID = tagnet_appointmentSPN_PartnerOrderHeaders.PartnerID
          AND d.PartnerPrimaryOrderID = tagnet_appointmentSPN_PartnerOrderHeaders.PartnerPrimaryOrderID
    )
;
   
    CREATE CLUSTERED INDEX IX_tempPoh_Partner ON #tempPoh(PartnerID, PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 3: Preload the Orders table (ord)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempOrders') IS NOT NULL
        DROP TABLE #tempOrders;

    SELECT *
    INTO #tempOrders
    FROM dbo.tagnet_appointmentspn_orders
    WHERE EXISTS (
        SELECT 1
        FROM #tempPoh poh
        WHERE poh.PartnerID = dbo.tagnet_appointmentspn_orders.PartnerID
          AND poh.PartnerPrimaryOrderID = dbo.tagnet_appointmentspn_orders.PartnerPrimaryOrderID
    );

    CREATE CLUSTERED INDEX IX_tempOrders_Partner ON #tempOrders(PartnerID, PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 4: Preload the Partners table (par)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempPartners') IS NOT NULL
        DROP TABLE #tempPartners;

    SELECT *
    INTO #tempPartners
    FROM tagnet_AppointmentSPN_Partners
    WHERE PartnerID IN (SELECT DISTINCT PartnerID FROM #tempPoh);

    CREATE CLUSTERED INDEX IX_tempPartners_PartnerID ON #tempPartners(PartnerID);

    -----------------------------------------------------------
    -- STEP 5: Preload the Billing table (JobRecID2COPSControlNumber)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempBilling') IS NOT NULL
        DROP TABLE #tempBilling;

    SELECT *
    INTO #tempBilling
    FROM dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber
    WHERE JobRecID IN (SELECT DISTINCT JobRecID FROM #tempOrders);

    CREATE CLUSTERED INDEX IX_tempBilling_JobRecID ON #tempBilling(JobRecID);

    -----------------------------------------------------------
    -- STEP 6: Preload the COPS Order File table (cops)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempCops') IS NOT NULL
        DROP TABLE #tempCops;

    SELECT *
    INTO #tempCops
    FROM dbo.tagnet_COPS_OrderFile
    WHERE ControlNumber IN (SELECT DISTINCT COPSControlNumber FROM #tempBilling)
      AND CompanyNumber IN (SELECT DISTINCT COPSCompanyNumber FROM #tempBilling);

    CREATE CLUSTERED INDEX IX_tempCops_Control ON #tempCops(ControlNumber, CompanyNumber);

    -----------------------------------------------------------
    -- STEP 7: Preload the Freight Items aggregation (items)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempItems') IS NOT NULL
        DROP TABLE #tempItems;

    SELECT
        pfi.PartnerPrimaryOrderID,
        SUM(quantityonboarded) AS onb,
        SUM(qbft) as cuft
    INTO #tempItems
    FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
    INNER JOIN #tempPoh poh
        ON poh.PartnerID = pfi.PartnerID
       AND poh.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID
    GROUP BY pfi.PartnerPrimaryOrderID;

    CREATE CLUSTERED INDEX IX_tempItems_PartnerPrimaryOrderID ON #tempItems(PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 8: Preload the Costing table (lc)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempCosting') IS NOT NULL
        DROP TABLE #tempCosting;

    SELECT *
    INTO #tempCosting
    FROM [tagnet].[dbo].[analysis_load_Costing]
    WHERE JobControlNumber IN (SELECT DISTINCT JobControlNumber FROM #tempOrders);

    CREATE CLUSTERED INDEX IX_tempCosting_JobControlNumber ON #tempCosting(JobControlNumber);

    -----------------------------------------------------------
    -- STEP 9: Preload the Partner Address Points table (pu)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempPu') IS NOT NULL
        DROP TABLE #tempPu;

    SELECT *
    INTO #tempPu
    FROM tagnet_AppointmentSPN_PartnerAddressPoints
    WHERE AddressType = 'LD'
      AND PartnerPrimaryOrderID IN (SELECT DISTINCT PartnerPrimaryOrderID FROM #tempPoh);

    CREATE CLUSTERED INDEX IX_tempPu_PartnerPrimaryOrderID ON #tempPu(PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 10: Preload the Zone table (z)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempZone') IS NOT NULL
        DROP TABLE #tempZone;

    SELECT *
    INTO #tempZone
    FROM tagnet_AppointmentSPN_ZoneByPro
    WHERE PartnerPrimaryOrderID IN (SELECT DISTINCT PartnerPrimaryOrderID FROM #tempPoh);

    CREATE CLUSTERED INDEX IX_tempZone_PartnerPrimaryOrderID ON #tempZone(PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 11: Preload the Order Notes table (notes)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempNotes') IS NOT NULL
        DROP TABLE #tempNotes;

    SELECT *
    INTO #tempNotes
    FROM tagnet_AppointmentSPN_OrderNotes
    WHERE NoteCode IN ('RE')
      AND PartnerPrimaryOrderID IN (SELECT DISTINCT PartnerPrimaryOrderID FROM #tempPoh);

    CREATE CLUSTERED INDEX IX_tempNotes_PartnerPrimaryOrderID ON #tempNotes(PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 12: Preload the Movement Events table (ob)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempOb') IS NOT NULL
        DROP TABLE #tempOb;

    SELECT *
    INTO #tempOb
    FROM tagnet_AppointmentSPN_OrderMovementEvents_Reporting
    WHERE MovementCode = 'SetOnboardScan'
      AND PartnerPrimaryOrderID IN (SELECT DISTINCT PartnerPrimaryOrderID FROM #tempPoh);

    CREATE CLUSTERED INDEX IX_tempOb_PartnerPrimaryOrderID ON #tempOb(PartnerPrimaryOrderID);

    -----------------------------------------------------------
    -- STEP 13: Preload the FA Events table (FA)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempFa') IS NOT NULL
        DROP TABLE #tempFa;

    SELECT *
    INTO #tempFa
    FROM tagnet_AppointmentSPN_FADate
    WHERE PartnerPrimaryOrderID IN (SELECT DISTINCT PartnerPrimaryOrderID FROM #tempPoh);

    CREATE CLUSTERED INDEX IX_tempFa_PartnerPrimaryOrderID ON #tempFa(PartnerPrimaryOrderID);
    -----------------------------------------------------------
    -- STEP 14: Preload the Pickup Child (VP or PU)
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#tempPickup') IS NOT NULL
        DROP TABLE #tempPickup;

    ;WITH ctePickup AS (
        SELECT
             o.*, z.[Zone], z.Distance,
             ROW_NUMBER() OVER (PARTITION BY o.PartnerID, PartnerPrimaryOrderID ORDER BY PUActualArrive) AS rn
        FROM tagnet_AppointmentSPN_Orders o
        CROSS APPLY (SELECT top 1 * FROM tagnet_Geo_Zipcode2Zone z WHERE z.PartnerID = 2 AND Origin_Zipcode = PUZipcode and Destination_Zipcode = DLZipcode) z        
        WHERE JobType IN ('VENDOR_PICKUP', 'PICKUP')
          AND (@PartnerID IS NULL OR o.PartnerID = @PartnerID)
    )
    SELECT *
    INTO #tempPickup
    FROM ctePickup
    WHERE rn = 1;

    CREATE CLUSTERED INDEX IX_tempPickup_Partner ON #tempPickup(PartnerID, PartnerPrimaryOrderID);
    -----------------------------------------------------------
    -- STEP 15: Preload the Total Miles
    -----------------------------------------------------------
    IF OBJECT_ID('tempdb..#totalMiles') IS NOT NULL
        DROP TABLE #totalMiles;

    SELECT o.*
    INTO #totalMiles
    FROM tagnet_AppointmentSPN_PartnerOrderNotes o
        INNER JOIN #tempPoh poh
        ON poh.PartnerID = o.PartnerID
       AND poh.PartnerPrimaryOrderID = o.PartnerPrimaryOrderID
    WHERE NoteCode = 'Distance'
 


    CREATE CLUSTERED INDEX IX_totalMiles_PartnerPrimaryOrderID ON #totalMiles(PartnerID, PartnerPrimaryOrderID);

   

    -------------------------------------------------------------------------
    -- STEP 13: Final Query – Use OUTER APPLY to get billing sums per order.
    -- We use OUTER APPLY so that for each order we return one row with the
    -- aggregated billing values from #tempBilling. If no billing record exists,
    -- we fall back on the aggregated values from the orders table.
    -------------------------------------------------------------------------
    SELECT
			[Control Number],
			CompanyNumber,
			[Source1],
			[MasterPartnerName],
			[NormalizedName],
			CustomerName,
			[Final Mile SP],
			LoadCity,
			[Final Mile Service],
			[Customer Name],
			[Customer Number],
			[Shipper Name],
			[PRO],
			HIInvoiceNo,
			HIInvoiceDate,
			[Inv Processed],
			OrderStatus,
			Reference1,
			Reference2,
			Zipcode AS [PU Zip],
			[DL Zip],
			[Delivery Zone],
			[RE Date],
			[Onboard Date],
			[Scheduled Date],
			[FA Date],
			[Delivery Date],
			[PU State],
			[PUFCP],
			[PU Zone],
			[DL State],
			[Total Miles],
			[Unload City],
			--1 AS [Order Cnt],
			case when ROW_NUMBER() OVER (PARTITION BY [Control Number] ORDER BY [Control Number])==1 then 1 else 0 end AS [Order Cnt],
			Pieces,
			Wgt,
			[Cb Ft],
			[Net Revenue],
			[Gross Revenue],
			[Total Expense],
			[Num Linehaul Legs],
			[Revenue - Base & Addon],
			[Revenue - Beyond],
			[Revenue - FSC],
			[Revenue - Misc],
			[COS - Delivery(EXT)],
			[COS - Linehaul(EXT)],
			[COS - Vendor Pickup(EXT)],
			[COS - Crossdock(EXT)],
			[COS - Resi Pickup(EXT)],
			[COS - Misc(EXT)],
			[External COS Total],
			[CA099COS],
			[GA099COS],
			[IN099COS],
			[PA099COS],
			[TX099COS],
			[CA047COS],
			[CA001COS],
			[CA032COS],
			[COS - Linehaul(INT)]
	FROM 
	(
		SELECT
			cops.ControlNumber AS [Control Number],
			cops.CompanyNumber,
			'Sales' AS [Source1],
			par.PartnerName AS [MasterPartnerName],
			dbo.FN_GetNormalizedPartnerName(par.PartnerID) AS [NormalizedName],
			cops.CustomerName,
			del.ServiceProviderID AS [Final Mile SP],
			pu.City AS LoadCity,
			del.ServiceLevel AS [Final Mile Service],
			cops.CustomerName AS [Customer Name],
			cops.CustomerNumber AS [Customer Number],
			poh.ShipperName AS [Shipper Name],
			ord.PartnerPrimaryOrderID AS [PRO],
			cops.HIInvoiceNo,
			cops.HIInvoiceDate,
			cops.OrderEntryDate AS [Inv Processed],
			del.OrderStatus,
			poh.Reference1,
			poh.Reference2,
			pu.Zipcode AS [PU Zip],
			del.DLZipcode AS [DL Zip],
			z.[Zone] AS [Delivery Zone],
			MIN(notes.NoteDate) AS [RE Date],
			MIN(ob.MovementDate) AS [Onboard Date],
			del.EventResourceDate AS [Scheduled Date],
			fa.FADate AS [FA Date],
			del.DLActualArrive as [Delivery Date],
			pu.State as [PU State],
			pick.ServiceProviderID as [PUFCP],
			pick.[Zone] as [PU Zone],
			del.DLState as [DL State],
			tm.Note as [Total Miles],
			del.DLCity as [Unload City],
			1 AS [Order Cnt],
			items.onb as Pieces,
			del.TotalWeight as Wgt,
			items.cuft as [Cb Ft],
			--- Net Revenue Here
			(ISNULL(BillAgg.BillRev, SUM(ISNULL(ord.CustomerInvoiceAmount,0)))
			- ISNULL(BillAgg.BillExp, SUM(ISNULL(ord.servicepartnerpaytotal,0)))) AS [Net Revenue],
			(ISNULL(BillAgg.BillRev, SUM(ISNULL(ord.CustomerInvoiceAmount,0)))) AS [Gross Revenue],
			(ISNULL(BillAgg.BillExp, SUM(ISNULL(ord.servicepartnerpaytotal,0)))) AS [Total Expense],
			billAgg.LineHaulCount as [Num Linehaul Legs],
			billAgg.RevenueBaseRateTotal as [Revenue - Base & Addon],
			billAgg.RevenueBeyondRateTotal as [Revenue - Beyond],
			billAgg.RevenueFSCRateTotal as [Revenue - FSC],
			billAgg.RevenueMiscTotal as [Revenue - Misc],
			billAgg.Bill_Total_Dl as [COS - Delivery(EXT)],
			billAgg.Bill_Total_Lh as [COS - Linehaul(EXT)],
			billAgg.Bill_Total_Vp as [COS - Vendor Pickup(EXT)],
			billAgg.Bill_Total_Cd as [COS - Crossdock(EXT)],
			billAgg.Bill_Total_Rp as [COS - Resi Pickup(EXT)],
			billAgg.[Bill_Total_Bl] as [COS - Misc(EXT)],
			billAgg.BillExp as [External COS Total],
			SUM(CASE WHEN ord.jobtype = 'CROSSDOCK' AND ord.ServiceProviderID = 'CA099' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [CA099COS],
			SUM(CASE WHEN ord.jobtype = 'CROSSDOCK' AND ord.ServiceProviderID = 'GA099' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [GA099COS],
			SUM(CASE WHEN ord.jobtype = 'CROSSDOCK' AND ord.ServiceProviderID = 'IN099' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [IN099COS],
			SUM(CASE WHEN ord.jobtype = 'CROSSDOCK' AND ord.ServiceProviderID = 'PA099' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [PA099COS],
			SUM(CASE WHEN ord.jobtype = 'CROSSDOCK' AND ord.ServiceProviderID = 'TX099' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [TX099COS],
			SUM(CASE WHEN ord.ServiceProviderID = 'CA047' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [CA047COS],
			SUM(CASE WHEN ord.ServiceProviderID = 'CA047' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [CA001COS],
			SUM(CASE WHEN ord.ServiceProviderID = 'CA047' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [CA032COS],
			SUM(CASE WHEN ord.JobType ='LINEHAUL' AND ord.ServiceProviderID = 'PDIB' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END) AS [COS - Linehaul(INT)]
			-- del.DLActualArrive AS [Delivery Date],
			-- cops.DLActualDate,
			-- (cops.RateAmount01 + cops.RateAmount10 + cops.RateAmount02 + cops.RateAmount03 +
			--  cops.RateAmount04 + cops.RateAmount05 + cops.RateAmount06 + cops.RateAmount07 +
			--  cops.RateAmount08 + cops.RateAmount09 + cops.RateAmount11) AS [CopsTotalRev],
			-- items.onb,
			-- poh.ShipperName,
			-- poh.DateAdded,
			-- poh.BillingSubmissionDate,
			-- -- For revenue, expense and cost line items, choose the billing sums if available; otherwise use the orders sums.
			-- ISNULL(BillAgg.BillRev, SUM(CASE WHEN ord.BillingStatusCode = 'I' THEN ord.CustomerInvoiceAmount ELSE 0 END)) AS Revenue,
			-- ISNULL(BillAgg.BillExp, SUM(CASE WHEN ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END)) AS Expense,
			-- ISNULL(BillAgg.Bill_Total_Dl, SUM(CASE WHEN ord.jobtype IN ('DELIVERY','ATTEMPT') AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END)) AS Total_Dl,
			-- ISNULL(BillAgg.Bill_Total_Lh, SUM(CASE WHEN ord.jobtype = 'LINEHAUL' AND ord.BillingStatusCode = 'I' THEN lc.OrderCost ELSE 0 END)) AS Total_Lh,
			-- ISNULL(BillAgg.Bill_Total_Vp, SUM(CASE WHEN ord.jobtype = 'VENDOR_PICKUP' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END)) AS Total_Vp,
			-- ISNULL(BillAgg.Bill_Total_Rp, SUM(CASE WHEN ord.jobtype = 'PICKUP' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END)) AS Total_Rp,
			-- ISNULL(BillAgg.Bill_Total_Cd, SUM(CASE WHEN ord.jobtype = 'CROSSDOCK' AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END)) AS Total_Cd,
			-- ISNULL(BillAgg.Bill_Total_Bl, SUM(CASE WHEN ord.jobtype IN ('BILLING','Tracking','Null','NULL') AND ord.BillingStatusCode = 'I' THEN ord.servicepartnerpaytotal ELSE 0 END)) AS Total_Bl
		FROM #tempPoh poh
		INNER JOIN #tempOrders ord
			 ON ord.PartnerID = poh.PartnerID
			AND ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		INNER JOIN #tempPartners par
			 ON par.PartnerID = poh.PartnerID
	   
		-- For the invoice details, use scalar subqueries to pick one record per order.
		LEFT JOIN #tempCops cops
			 ON cops.ControlNumber = (
				 SELECT TOP 1 COPSControlNumber
				 FROM dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber
				 WHERE JobRecID = ord.JobRecID
				 ORDER BY JobRecID  -- adjust ordering as needed
			 )
			 AND cops.CompanyNumber = (
				 SELECT TOP 1 COPSCompanyNumber
				 FROM dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber
				 WHERE JobRecID = ord.JobRecID
				 ORDER BY JobRecID  -- adjust ordering as needed
			 )
		 -- Use OUTER APPLY to aggregate billing values for this order
		OUTER APPLY (
		   SELECT
			  SUM(o.CustomerInvoiceAmount) AS BillRev,
			  SUM(o.servicepartnerpaytotal) AS BillExp,
			  SUM(CASE WHEN o.BillingStatusCode = 'I' AND o.jobtype IN ('DELIVERY','ATTEMPT') THEN o.servicepartnerpaytotal ELSE 0 END) AS Bill_Total_Dl,
			  SUM(CASE WHEN o.BillingStatusCode = 'I' AND o.jobtype = 'LINEHAUL' THEN o.servicepartnerpaytotal ELSE 0 END) AS Bill_Total_Lh,
			  SUM(CASE WHEN o.BillingStatusCode = 'I' AND o.jobtype = 'VENDOR_PICKUP' THEN o.servicepartnerpaytotal ELSE 0 END) AS Bill_Total_Vp,
			  SUM(CASE WHEN o.BillingStatusCode = 'I' AND o.jobtype = 'PICKUP' THEN o.servicepartnerpaytotal ELSE 0 END) AS Bill_Total_Rp,
			  SUM(CASE WHEN o.BillingStatusCode = 'I' AND o.jobtype = 'CROSSDOCK' THEN o.servicepartnerpaytotal ELSE 0 END) AS Bill_Total_Cd,
			  SUM(CASE WHEN o.BillingStatusCode = 'I' AND o.jobtype IN ('BILLING','Tracking','Null','NULL') THEN o.servicepartnerpaytotal ELSE 0 END) AS Bill_Total_Bl,
			  SUM(CASE WHEN o.JobType= 'LINEHAUL' THEN 1 ELSE 0 END) AS LineHaulCount,
			  SUM(ISNULL(o.RevenueBaseRate, 0)) AS RevenueBaseRateTotal,
			  SUM(ISNULL(o.RevenueBeyond, 0) ) AS RevenueBeyondRateTotal,
			  SUM(ISNULL(o.RevenueFSC, 0) ) AS RevenueFSCRateTotal,
			  SUM(ISNULL(o.RevenueTechnology, 0) ) AS RevenueMiscTotal
		   FROM #tempBilling b
		   INNER JOIN dbo.tagnet_appointmentspn_orders o
			  ON o.JobRecID = b.JobRecID
		   WHERE o.PartnerID = ord.PartnerID
			 AND o.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
			 AND ISNULL(b.COPSControlNumber, 0) = ISNULL(cops.ControlNumber, 0)
			GROUP BY b.COPSControlNumber
		) BillAgg
		LEFT JOIN #tempItems items
			 ON items.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
		LEFT JOIN #tempCosting lc
			 ON lc.JobControlNumber = ord.JobControlNumber
		INNER JOIN #tempDel del
			 ON del.PartnerID = poh.PartnerID
			AND del.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		INNER JOIN #tempPu pu
			 ON pu.PartnerID = poh.PartnerID
			AND pu.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		LEFT JOIN #tempZone z
			 ON z.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		LEFT JOIN #tempNotes notes
			 ON notes.PartnerID = poh.PartnerID
			AND notes.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		LEFT JOIN #tempOb ob
			 ON ob.PartnerID = poh.PartnerID
			AND ob.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		LEFT JOIN #tempFa fa
			 ON  fa.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		LEFT JOIN #tempPickup pick
			 ON pick.PartnerID = poh.PartnerID
			AND pick.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		LEFT JOIN #totalMiles tm
			 ON tm.PartnerID = poh.PartnerID
			AND tm.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
		WHERE
			 NOT EXISTS (
				 SELECT TOP 1 1
				 FROM dbo.tagnet_AppointmentSPN_Orders
				 WHERE partnerid = poh.partnerid
				   AND PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID  
				   AND JobType = 'DELIVERY'
				   AND ISNULL(BillingStatusCode, '') = ''
				   AND JobType = 'DELIEVRY'
			 )
		GROUP BY
			ord.PartnerPrimaryOrderID,
			cops.ControlNumber,
			cops.CustomerName,
			cops.CustomerNumber,
			cops.HIInvoiceNo,
			cops.CompanyNumber,
			cops.HIInvoiceDate,
			cops.DLActualDate,
			(cops.RateAmount01 + cops.RateAmount10 + cops.RateAmount02 + cops.RateAmount03 +
			 cops.RateAmount04 + cops.RateAmount05 + cops.RateAmount06 + cops.RateAmount07 +
			 cops.RateAmount08 + cops.RateAmount09 + cops.RateAmount11),
			poh.ShipperName,
			poh.DateAdded,
			poh.BillingSubmissionDate,
			items.onb,
			par.PartnerName,
			par.PartnerID,
			del.ServiceProviderID,
			pu.City,
			del.ServiceLevel,
			cops.OrderEntryDate,
			del.OrderStatus,
			poh.Reference1,
			poh.Reference2,
			pu.Zipcode,
			del.DLZipcode,
			z.[Zone],
			notes.NoteDate,
			del.EventResourceDate,
			 fa.FADate,
			pu.State,
			pick.ServiceProviderID,
			pick.[Zone],
			del.DLState,
			tm.Note,
			del.DLCity,
			-- 1 AS [Order Cnt],
			del.TotalWeight,
			items.cuft,
			del.DLActualArrive,
			BillAgg.BillRev,
			BillAgg.BillExp,
			BillAgg.Bill_Total_Dl,
			BillAgg.Bill_Total_Lh,
			BillAgg.Bill_Total_Vp,
			BillAgg.Bill_Total_Rp,
			BillAgg.Bill_Total_Cd,
			BillAgg.Bill_Total_Bl,
			BillAgg.LineHaulCount,
			BillAgg.RevenueBaseRateTotal,
			BillAgg.RevenueBeyondRateTotal,
			BillAgg.RevenueFSCRateTotal,
			BillAgg.RevenueMiscTotal,
			BillAgg.BillExp
        )X
        ;
END
GO