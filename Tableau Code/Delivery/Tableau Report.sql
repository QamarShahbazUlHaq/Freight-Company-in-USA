-- Custom SQL extracted from Tableau workbook: Tableau Report
-- Project: Delivery   Workbook ID: e9569664-a060-4553-9f75-3b2e2c80dd53
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT PartnerPrimaryOrderID, ServiceProviderID, EventResourceDate, OverrideWindowStart, DLActualArrive
-- CASE WHEN DLActualArrive >>=  Convert(datetime, Convert(char(10), EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) AND DLActualArrive <<=  Convert(datetime, Convert(char(10), EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) THEN 'True' ELSE 'False' END as WithinWindow
-- OverrideWindowStart, EventResourceDate
-- , CAST(CONCAT( CAST(EventResourceDate as Date), 'T',CAST(OverrideWindowEnd as time)) as datetime)  
FROM tagnet_AppointmentDispatchSPN_OrderInfo oi 
WHERE EventResourceDate >>= <[Parameters].[Parameter 1]>
and eventresourcedate << <[Parameters].[Parameter 2]>
AND OverrideWindowStart IS NULL

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT PartnerPrimaryOrderID, AccessorialCode, AccessorialInternalNote
, tao.EventResourceDate, tao.DriverUsername, tao.ServiceProviderID
 FROM tagnet_AppointmentSPN_OrderAccessorials occ 
INNER JOIN tagnet_AppointmentDispatchSPN_OrderInfo tao on tao.JobRecID = occ.JobRecID
WHERE occ.AccessorialCode = 'Service Failure'
AND occ.CreatedDate >>= <[Parameters].[Parameter 1]>
AND occ.CreatedDate << <[Parameters].[Parameter 2]>

-- ===== [3] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query2 =====
SELECT oi.PartnerPrimaryOrderID, oi.ServiceProviderID, EventResourceDate
, oi.DLSignature, oi.OrderStatus, isIdp.BusinessTypeId
 FROM tagnet_AppointmentDispatchSPN_OrderInfo oi 
 INNER JOIN tagnet_AppointmentSPN_Orders isIdp on oi.JobControlNumber = isIdp.JobControlNumber
 AND BusinessTypeId IS NULL
WHERE oi.OrderState = 5 and EventResourceDate IS NULL 
AND oi.DLActualArrive >>= <[Parameters].[Parameter 1]>
AND oi.DLActualArrive << <[Parameters].[Parameter 2]>

-- ===== [4] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query3 =====
SELECT  ton.username, spn.ServiceProviderID, NOteCode, NoteDate, ton.PartnerPrimaryOrderID, Note FROM tagnet_AppointmentSPN_OrderNotes ton 
INNER JOIN tagnet_UserSPN2ServiceProviderID spn on spn.username = ton.username
WHERE NoteCode IN ('NA', 'RI', 'SR', 'TB', 'FF') -- FF Freight not Found, OH - Over DOT Hours
AND NoteDate >>= <[Parameters].[Parameter 1]>
AND NoteDate << <[Parameters].[Parameter 2]>

-- ===== [5] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query4 =====
SELECT EventResourceDate, ServiceProviderID, NoteCode, NoteDate, oi.DLActualArrive,oi.PartnerPrimaryOrderID, oi.ServiceLevel,DriverUsername 
FROM tagnet_AppointmentDispatchSPN_OrderInfo oi 
INNER JOIN tagnet_AppointmentSPN_OrderNotes pc on pc.PartnerPrimaryOrderID = oi.PartnerPrimaryOrderID
AND NoteDate >>= CAST(EventResourceDate as Date)
AND NoteDate << CAST(DATEADD(d,1,EventResourceDate) as Date)
and pc.NoteCode IN ('PC')
WHERE EventResourceDate >>= <[Parameters].[Parameter 1]>
and EventResourceDate << <[Parameters].[Parameter 2]>

-- ===== [6] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query5 =====
SELECT 
	oi.PartnerPrimaryOrderID, 
	oi.ServiceProviderID,
	Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) WindowStart,
	Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) WindowEnd,
	oi.DLActualArrive,
	oi.PUActualArrive,
	CASE 
		WHEN 
			oi.DLActualArrive <<  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) 
			THEN 'Before'
		WHEN 
			oi.DLActualArrive >>=  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) 
			AND oi.DLActualArrive <<=  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) 
			THEN 'Within'
		WHEN 
			oi.DLActualArrive >>  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) 
			THEN 'After'
		ELSE 'False' 
	END as WithinWindow,
	coalesce(n.PreCall,'FAIL') precall

FROM tagnet_AppointmentDispatchSPN_OrderInfo oi
left join 
(
	SELECT   oi.PartnerPrimaryOrderID,
	CASE 
		WHEN 
				pc.NoteDate >>=  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) 
				AND pc.NoteDate <<  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) 
				THEN 'PASS'
				ELSE 'FAIL'
		END as PreCall,
		ROW_NUMBER() OVER(partition by oi.PartnerPrimaryOrderID order by NoteDate desc ) r
	--EventResourceDate, ServiceProviderID, NoteCode, NoteDate, oi.DLActualArrive, oi.ServiceLevel,DriverUsername
	FROM tagnet_AppointmentDispatchSPN_OrderInfo oi
	INNER JOIN tagnet_AppointmentSPN_OrderNotes pc
		on pc.PartnerPrimaryOrderID = oi.PartnerPrimaryOrderID
		AND NoteDate >>= CAST(EventResourceDate as Date)
		AND NoteDate << CAST(DATEADD(d,1,EventResourceDate) as Date)
		and pc.NoteCode IN ('PC')
	WHERE EventResourceDate >>= DATEADD(DAY, -30, <[Parameters].[Parameter 1]>) 
	and EventResourceDate << <[Parameters].[Parameter 2]>
)n 
on oi.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
and n.r=1 
WHERE oi.EventResourceDate >>= <[Parameters].[Parameter 1]>
and oi.EventResourceDate << <[Parameters].[Parameter 2]>
AND oi.DLActualArrive IS NOT NULL

-- ===== [7] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query6 =====
SELECT * FROM tagnet_AppointmentSPN_OrderNotes
WHERE NoteCode = 'ZD'
AND NoteDate >>= <[Parameters].[Parameter 1]>
AND NoteDate << <[Parameters].[Parameter 2]>
AND (Note like '%Compliment%' OR Note Like '%Complaint%')

-- ===== [8] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query3 =====
SELECT  ton.username, spn.ServiceProviderID, NOteCode, NoteDate, ton.PartnerPrimaryOrderID, Note FROM tagnet_AppointmentSPN_OrderNotes ton 
INNER JOIN tagnet_UserSPN2ServiceProviderID spn on spn.username = ton.username
WHERE NoteCode IN ('NA', 'RI', 'SR', 'TB', 'FF') -- FF Freight not Found, OH - Over DOT Hours
AND NoteDate >>= <[Parameters].[Parameter 1]>
AND NoteDate << <[Parameters].[Parameter 2]>

-- ===== [9] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query6 =====
SELECT * FROM tagnet_AppointmentSPN_OrderNotes
WHERE NoteCode = 'ZD'
AND NoteDate >>= <[Parameters].[Parameter 1]>
AND NoteDate << <[Parameters].[Parameter 2]>
AND (Note like '%Compliment%' OR Note Like '%Complaint%')

-- ===== [10] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query2 =====
SELECT oi.PartnerPrimaryOrderID, oi.ServiceProviderID, EventResourceDate
, oi.DLSignature, oi.OrderStatus, isIdp.BusinessTypeId
 FROM tagnet_AppointmentDispatchSPN_OrderInfo oi 
 INNER JOIN tagnet_AppointmentSPN_Orders isIdp on oi.JobControlNumber = isIdp.JobControlNumber
 AND BusinessTypeId IS NULL
WHERE oi.OrderState = 5 and EventResourceDate IS NULL 
AND oi.DLActualArrive >>= <[Parameters].[Parameter 1]>
AND oi.DLActualArrive << <[Parameters].[Parameter 2]>

-- ===== [11] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query4 =====
SELECT EventResourceDate, ServiceProviderID, NoteCode, NoteDate, oi.DLActualArrive,oi.PartnerPrimaryOrderID, oi.ServiceLevel,DriverUsername 
FROM tagnet_AppointmentDispatchSPN_OrderInfo oi 
INNER JOIN tagnet_AppointmentSPN_OrderNotes pc on pc.PartnerPrimaryOrderID = oi.PartnerPrimaryOrderID
AND NoteDate >>= CAST(EventResourceDate as Date)
AND NoteDate << CAST(DATEADD(d,1,EventResourceDate) as Date)
and pc.NoteCode IN ('PC')
WHERE EventResourceDate >>= <[Parameters].[Parameter 1]>
and EventResourceDate << <[Parameters].[Parameter 2]>

-- ===== [12] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query1 =====
SELECT PartnerPrimaryOrderID, AccessorialCode, AccessorialInternalNote
, tao.EventResourceDate, tao.DriverUsername, tao.ServiceProviderID
 FROM tagnet_AppointmentSPN_OrderAccessorials occ 
INNER JOIN tagnet_AppointmentDispatchSPN_OrderInfo tao on tao.JobRecID = occ.JobRecID
WHERE occ.AccessorialCode = 'Service Failure'
AND occ.CreatedDate >>= <[Parameters].[Parameter 1]>
AND occ.CreatedDate << <[Parameters].[Parameter 2]>

-- ===== [13] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query5 =====
SELECT 
	oi.PartnerPrimaryOrderID, 
	oi.ServiceProviderID,
	Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) WindowStart,
	Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) WindowEnd,
	oi.DLActualArrive,
	oi.PUActualArrive,
	CASE 
		WHEN 
			oi.DLActualArrive <<  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) 
			THEN 'Before'
		WHEN 
			oi.DLActualArrive >>=  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) 
			AND oi.DLActualArrive <<=  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) 
			THEN 'Within'
		WHEN 
			oi.DLActualArrive >>  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) 
			THEN 'After'
		ELSE 'False' 
	END as WithinWindow,
	coalesce(n.PreCall,'FAIL') precall

FROM tagnet_AppointmentDispatchSPN_OrderInfo oi
left join 
(
	SELECT   oi.PartnerPrimaryOrderID,
	CASE 
		WHEN 
				pc.NoteDate >>=  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) 
				AND pc.NoteDate <<  Convert(datetime, Convert(char(10), oi.EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) 
				THEN 'PASS'
				ELSE 'FAIL'
		END as PreCall,
		ROW_NUMBER() OVER(partition by oi.PartnerPrimaryOrderID order by NoteDate desc ) r
	--EventResourceDate, ServiceProviderID, NoteCode, NoteDate, oi.DLActualArrive, oi.ServiceLevel,DriverUsername
	FROM tagnet_AppointmentDispatchSPN_OrderInfo oi
	INNER JOIN tagnet_AppointmentSPN_OrderNotes pc
		on pc.PartnerPrimaryOrderID = oi.PartnerPrimaryOrderID
		AND NoteDate >>= CAST(EventResourceDate as Date)
		AND NoteDate << CAST(DATEADD(d,1,EventResourceDate) as Date)
		and pc.NoteCode IN ('PC')
	WHERE EventResourceDate >>= DATEADD(DAY, -30, <[Parameters].[Parameter 1]>) 
	and EventResourceDate << <[Parameters].[Parameter 2]>
)n 
on oi.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
and n.r=1 
WHERE oi.EventResourceDate >>= <[Parameters].[Parameter 1]>
and oi.EventResourceDate << <[Parameters].[Parameter 2]>
AND oi.DLActualArrive IS NOT NULL

-- ===== [14] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT PartnerPrimaryOrderID, ServiceProviderID, EventResourceDate, OverrideWindowStart, DLActualArrive
-- CASE WHEN DLActualArrive >>=  Convert(datetime, Convert(char(10), EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowStart, 108), 103) AND DLActualArrive <<=  Convert(datetime, Convert(char(10), EventResourceDate, 103) + ' ' + Convert(char(8), OverrideWindowEnd, 108), 103) THEN 'True' ELSE 'False' END as WithinWindow
-- OverrideWindowStart, EventResourceDate
-- , CAST(CONCAT( CAST(EventResourceDate as Date), 'T',CAST(OverrideWindowEnd as time)) as datetime)  
FROM tagnet_AppointmentDispatchSPN_OrderInfo oi 
WHERE EventResourceDate >>= <[Parameters].[Parameter 1]>
and eventresourcedate << <[Parameters].[Parameter 2]>
AND OverrideWindowStart IS NULL

