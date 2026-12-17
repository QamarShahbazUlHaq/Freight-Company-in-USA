-- SQL_OPTIMIZED version of sql/FragilePak_Orders.sql: same query, but it first copies only this report's orders
-- (and their headers, addresses, references and scan events) into small indexed temp tables,
-- instead of scanning the whole database. Output verified identical to the original.
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

-- ===== OPTIMIZED: copy only the rows this report needs into indexed temp tables =====
-- (main query below is unchanged, it just reads these small tables instead of the full ones)
SET NOCOUNT ON;
DROP TABLE IF EXISTS #opt_Orders_FragilePak_Orders;
DROP TABLE IF EXISTS #opt_Headers_FragilePak_Orders;
DROP TABLE IF EXISTS #opt_AddressPoints_FragilePak_Orders;
DROP TABLE IF EXISTS #opt_AddRefs_FragilePak_Orders;
DROP TABLE IF EXISTS #opt_MoveEvents_FragilePak_Orders;
DROP TABLE IF EXISTS #opt_Keys_FragilePak_Orders;
SELECT DISTINCT Orders.PartnerPrimaryOrderID INTO #opt_Keys_FragilePak_Orders
FROM dbo.tagnet_appointmentSPN_Orders AS Orders
	INNER JOIN dbo.tagnet_AppointmentSPN_Partners AS Partners ON Partners.PartnerID = Orders.PartnerID
	LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders AS Headers ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
WHERE OrderState NOT IN (
			10
			,50
			,82
			)
		AND Dateadded >= DATEADD(DAY, - 60, GETDATE())
	and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG');
CREATE UNIQUE CLUSTERED INDEX cx ON #opt_Keys_FragilePak_Orders (PartnerPrimaryOrderID);
SELECT JobRecID, PartnerID, PartnerPrimaryOrderID, OrderState, OrderStatus, JobType, ServiceProviderID, PUActualArrive, DLState, DLZipcode, DLActualArrive, ServiceLevel INTO #opt_Orders_FragilePak_Orders FROM dbo.tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_FragilePak_Orders);
CREATE CLUSTERED INDEX cx ON #opt_Orders_FragilePak_Orders (PartnerPrimaryOrderID, JobType);
CREATE INDEX ix_jr ON #opt_Orders_FragilePak_Orders (JobRecID);
SELECT PartnerID, PartnerPrimaryOrderID, DateAdded, ShipperName, ServiceLevel INTO #opt_Headers_FragilePak_Orders FROM dbo.tagnet_AppointmentSPN_PartnerOrderHeaders WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_FragilePak_Orders);
CREATE CLUSTERED INDEX cx ON #opt_Headers_FragilePak_Orders (PartnerPrimaryOrderID);
SELECT PartnerID, PartnerPrimaryOrderID, AddressType, Name, Address1, City, State, Zipcode INTO #opt_AddressPoints_FragilePak_Orders FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_FragilePak_Orders);
CREATE CLUSTERED INDEX cx ON #opt_AddressPoints_FragilePak_Orders (PartnerPrimaryOrderID, AddressType);
SELECT PartnerID, PartnerPrimaryOrderID, ReferenceType, Reference INTO #opt_AddRefs_FragilePak_Orders FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_FragilePak_Orders);
CREATE CLUSTERED INDEX cx ON #opt_AddRefs_FragilePak_Orders (PartnerPrimaryOrderID, ReferenceType);
SELECT JobRecID, MovementDate, MovementCode, MovementFacilityId INTO #opt_MoveEvents_FragilePak_Orders FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM #opt_Orders_FragilePak_Orders);
CREATE CLUSTERED INDEX cx ON #opt_MoveEvents_FragilePak_Orders (JobRecID, MovementCode);
-- ===== original main query (only the table names changed) =====
select *
from 
(
	SELECT Partners.PartnerName
		,Headers.ShipperName
		,CASE 
			WHEN Ref.Reference IS NULL
				THEN Headers.ShipperName
			ELSE Ref.Reference
			END [Customer]
		,Orders.PartnerPrimaryOrderID
		,ld.Zipcode
		,ul.zipcode as zipcode_UL
		,UL.STATE
		,Headers.DateAdded
		,ISNULL(onbscan.onb, MAX(VP.puActualArrive)) AS [Onboard]
		,MAX(ConfirmedDL.lastdl) AS [Delivered]
		,CASE 
			WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0
				THEN 'TRUE'
			ELSE 'FALSE'
			END AS [Return]
		,CASE 
			WHEN COUNT(ld.ServiceProviderID) > 0
				THEN 'TRUE'
			ELSE 'FALSE'
			END AS [Final Mile?]
	FROM #opt_Orders_FragilePak_Orders AS Orders
	INNER JOIN dbo.tagnet_AppointmentSPN_Partners AS Partners ON Partners.PartnerID = Orders.PartnerID
	LEFT JOIN #opt_Headers_FragilePak_Orders AS Headers ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT PartnerPrimaryOrderID
			,DLActualArrive
			,PUActualArrive
		FROM #opt_Orders_FragilePak_Orders
		WHERE Jobtype = 'vendor_pickup'
			AND OrderStatus != 'Canceled/Ignore'
		) AS VP ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT PartnerPrimaryOrderID
			,ReferenceType
			,Reference
		FROM #opt_AddRefs_FragilePak_Orders
		WHERE ReferenceType = 'TG'
		) AS Ref ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT PartnerPrimaryOrderID
			,MAX(DLActualArrive) lastdl
		FROM #opt_Orders_FragilePak_Orders
		WHERE Jobtype = 'delivery'
			AND Orderstatus != 'Canceled/Ignore'
			AND Orderstatus IN (
				'Delivered and Approved'
				,'Confirmed Returned'
				,'Confirmed Destroyed'
				,'Orginal Return'
				,'LINEHAUL_RETURN'
				)
		GROUP BY PartnerPrimaryOrderID
		) AS ConfirmedDL ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT PartnerPrimaryOrderID
			,DLActualArrive
			,DLZipcode
			,OrderStatus
		FROM #opt_Orders_FragilePak_Orders
		WHERE Jobtype = 'delivery'
			AND Orderstatus != 'Canceled/Ignore'
		) AS DLstate ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT b.PartnerPrimaryOrderID
			,MIN(a.MovementDate) onb
		FROM #opt_MoveEvents_FragilePak_Orders a
		INNER JOIN #opt_Orders_FragilePak_Orders b ON b.jobrecid = a.JobRecID
		WHERE a.movementcode IN (
				'SetOnboardScan'
				,'SetTruckLoad'
				,'SetTruckUnload'
				)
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
		GROUP BY b.PartnerPrimaryOrderID
		) onbscan ON onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT origin.partnerprimaryorderid
			,origin.AddressType
			,origin.Name
			,origin.City
			,origin.STATE
			,origin.Zipcode
			,spn.ServiceProviderID
			,origin.Address1
		FROM #opt_AddressPoints_FragilePak_Orders origin
		LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn ON spn.ServiceProviderID = LEFT(origin.Name, 5)
		WHERE Addresstype = 'LD'
		) AS LD ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT partnerprimaryorderid
			,AddressType
			,Name
			,City
			,STATE
			,Zipcode
		FROM #opt_AddressPoints_FragilePak_Orders
		WHERE Addresstype = 'UL'
		) AS UL ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT PartnerPrimaryOrderID
			,DLActualArrive
			,OrderStatus
			,servicelevel
		FROM #opt_Orders_FragilePak_Orders
		WHERE ServiceLevel = 'return'
			AND Orderstate NOT IN (
				10
				,50
				,82
				)
		) AS returnservice ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	WHERE OrderState NOT IN (
			10
			,50
			,82
			)
		AND Dateadded >= DATEADD(DAY, - 60, GETDATE())
	and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')

	GROUP BY Partners.PartnerName
		,Headers.ShipperName
		,ld.Zipcode
		,ul.zipcode
		,UL.STATE
		,Ref.Reference
		,Orders.PartnerPrimaryOrderID
		,Orders.PartnerID
		,Headers.DateAdded
		,onbscan.onb
		,ConfirmedDL.lastdl
) X
where   [Onboard] BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 10, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3)))) 
OR     [Delivered] BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 10, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
OR     DateAdded BETWEEN CONVERT(DATETIME2(3), DATEADD(DAY, - 10, CAST(GETDATE() AS DATE)))
			AND DATEADD(MILLISECOND, - 1, DATEADD(DAY, - 1, CAST(CAST(GETDATE() AS DATE) AS DATETIME2(3))))
ORDER BY DateAdded DESC
