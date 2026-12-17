-- Custom SQL extracted from Tableau workbook: Scorecard Leaderboard -NEW SCORECARD-Extract
-- Project: Personal Space   Workbook ID: 263606e1-4b00-42a8-b58d-bf86d3f9651e
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT
[Scorecard_EDemand].[Deliveries] AS [Deliveries (Scorecard_EDemand)],
  [Scorecard_EDemand].[ExpectedScans] AS [ExpectedScans (Scorecard_EDemand)],
  [Scorecard_EDemand].[FC] AS [FC (Scorecard_EDemand)],
  [Scorecard_EDemand].[LoadDate] AS [LoadDate],
  [Scorecard_EDemand].[OFDscans] AS [OFDscans (Scorecard_EDemand)],
  [Scorecard_EDemand].[Orders With Precall] AS [Orders With Precall],
  [Scorecard_EDemand].[Precall] AS [Precall (Scorecard_EDemand)],
  [Scorecard_EDemand].[ddate] AS [ddate (Scorecard_EDemand)],
  [Scorecard_EDemand].[eDemand] AS [eDemand (Scorecard_EDemand)],
  [Scorecard_EDemand].[partnerid] AS [partnerid (Scorecard_EDemand)],
  [Scorecard_EDemand].[partnerprimaryorderid] AS [partnerprimaryorderid (Scorecard_EDemand)],
  [Scorecard_EDemand].[Route] as [Route],
  [Scorecard_EDemand].[Driver Name] as [Home Delivery specialist],
  [Scorecard_EDemand].[Delivery Window] as [Delivery Window],
  [Scorecard_FirstAvailable].[FA Days] as [FA Days]

FROM [cache].[Scorecard_EDemand] [Scorecard_EDemand]

left join [cache].[Scorecard_FirstAvailable] on
[cache].[Scorecard_FirstAvailable].[partnerprimaryorderid] = [Scorecard_EDemand].[partnerprimaryorderid]

WHERE ddate >> <[Parameters].[Parameter 1]>
AND ddate <<= <[Parameters].[Parameter 2]>

-- ===== [2] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
SELECT [Scorecard_FirstAvailable].[Distance] AS [Distance (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[FA Days] AS [FA Days (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[FCP] AS [FCP (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[Mileage Range] AS [Mileage Range (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[RE Date] AS [RE Date (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[fanote] AS [fanote (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[loadDate] AS [loadDate],
  [Scorecard_FirstAvailable].[partnerid] AS [partnerid],
  [Scorecard_FirstAvailable].[partnerprimaryorderid] AS [partnerprimaryorderid (Scorecard_FirstAvailable)]
FROM [cache].[Scorecard_FirstAvailable] [Scorecard_FirstAvailable]
WHERE [RE Date] >>= <[Parameters].[Parameter 1]>
AND [RE Date] <<= <[Parameters].[Parameter 2]>

-- ===== [3] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada2 =====
SELECT [Location] AS FC,
  [NoteDate] AS [NoteDate],
  count(*) as [Count of LF]
FROM [cache].[Scorecard_LostFreight]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
and notedate <<= <[Parameters].[Parameter 2]>
Group by [Location],[NoteDate]

-- ===== [4] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada =====
SELECT [Scorecard_Reschedules].[LoadDate] AS [LoadDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NOteCode] AS [NOteCode (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[Note] AS [Note (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NoteDate] AS [NoteDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[ServiceProviderID] AS [ServiceProviderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[partnerid] AS [partnerid (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[username] AS [username (Scorecard_Reschedules)]
FROM [cache].[Scorecard_Reschedules] [Scorecard_Reschedules]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
AND [NoteDate] <<= <[Parameters].[Parameter 2]>

-- ===== [5] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada1 =====
SELECT [Scorecard_ServiceFailures].[AccessorialCode] AS [AccessorialCode (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[AccessorialInternalNote] AS [AccessorialInternalNote (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[CreatedDate] AS [CreatedDate],
  [Scorecard_ServiceFailures].[DriverUsername] AS [DriverUsername (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[EventResourceDate] AS [EventResourceDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[LoadDate] AS [LoadDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[ServiceProviderID] AS [ServiceProviderID (Scorecard_ServiceFailures)]
FROM [cache].[Scorecard_ServiceFailures] [Scorecard_ServiceFailures]
WHERE [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>

-- ===== [6] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
SELECT [Timely_Resorces].[Job_Rec_ID] AS [Job_Rec_ID],
  [Timely_Resorces].[Partner_id] AS [Partner_id],
  [Timely_Resorces].[Partner_name] AS [Partner_name],
  [Timely_Resorces].[Zone] AS [Zone],
  [Timely_Resorces].[attempted_date_1] AS [attempted_date_1 (Timely_Resorces)],
  [Timely_Resorces].[attempted_date_2] AS [attempted_date_2 (Timely_Resorces)],
  [Timely_Resorces].[attempted_date_3] AS [attempted_date_3 (Timely_Resorces)],
  [Timely_Resorces].[days_in_disposition_needed] AS [days_in_disposition_needed (Timely_Resorces)],
  [Timely_Resorces].[days_in_resources_needed] AS [days_in_resources_needed (Timely_Resorces)],
  [Timely_Resorces].[delivery_date_scheduled] AS [delivery_date_scheduled (Timely_Resorces)],
  [Timely_Resorces].[dl_zip_code] AS [dl_zip_code (Timely_Resorces)],
  [Timely_Resorces].[fcp] AS [fcp (Timely_Resorces)],
  [Timely_Resorces].[first_available_date_fa] AS [first_available_date_fa (Timely_Resorces)],
  [Timely_Resorces].[is_fan_route] AS [is_fan_route (Timely_Resorces)],
  [Timely_Resorces].[job_control_number] AS [job_control_number (Timely_Resorces)],
  [Timely_Resorces].[offered_date_1] AS [offered_date_1 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_2] AS [offered_date_2 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_3] AS [offered_date_3 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_4] AS [offered_date_4 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_5] AS [offered_date_5 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_6] AS [offered_date_6 (Timely_Resorces)],
  [Timely_Resorces].[order_state] AS [order_state (Timely_Resorces)],
  [Timely_Resorces].[partner_primary_order_id] AS [partner_primary_order_id (Timely_Resorces)],
  [Timely_Resorces].[qty_onboarded] AS [qty_onboarded (Timely_Resorces)],
  [Timely_Resorces].[re_date] AS [re_date (Timely_Resorces)],
  [Timely_Resorces].[reschedule_code] AS [reschedule_code (Timely_Resorces)],
  [Timely_Resorces].[scheduled_on] AS [scheduled_on (Timely_Resorces)],
  [Timely_Resorces].[scheduled_on_timestamp] AS [scheduled_on_timestamp],
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)]
FROM [cache].[Timely_Resorces] [Timely_Resorces]

where[Timely_Resorces].[delivery_date_scheduled] >> <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[delivery_date_scheduled] as date) <<= <[Parameters].[Parameter 2]>
and Zone not in ('ZZ','YY')

-- ===== [7] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

-- ===== [8] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
SELECT 
		[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<< <[Parameters].[Parameter 2]>

		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID], CAST([AddedToTable] as date)

-- ===== [9] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT
[Scorecard_EDemand].[Deliveries] AS [Deliveries (Scorecard_EDemand)],
  [Scorecard_EDemand].[ExpectedScans] AS [ExpectedScans (Scorecard_EDemand)],
  [Scorecard_EDemand].[FC] AS [FC (Scorecard_EDemand)],
  [Scorecard_EDemand].[LoadDate] AS [LoadDate],
  [Scorecard_EDemand].[OFDscans] AS [OFDscans (Scorecard_EDemand)],
  [Scorecard_EDemand].[Orders With Precall] AS [Orders With Precall],
  [Scorecard_EDemand].[Precall] AS [Precall (Scorecard_EDemand)],
  [Scorecard_EDemand].[ddate] AS [ddate (Scorecard_EDemand)],
  [Scorecard_EDemand].[eDemand] AS [eDemand (Scorecard_EDemand)],
  [Scorecard_EDemand].[partnerid] AS [partnerid (Scorecard_EDemand)],
  [Scorecard_EDemand].[partnerprimaryorderid] AS [partnerprimaryorderid (Scorecard_EDemand)],
  [Scorecard_EDemand].[Route] as [Route],
  [Scorecard_EDemand].[Driver Name] as [Home Delivery specialist],
  [Scorecard_EDemand].[Delivery Window] as [Delivery Window],
  [Scorecard_FirstAvailable].[FA Days] as [FA Days]

FROM [cache].[Scorecard_EDemand] [Scorecard_EDemand]

left join [cache].[Scorecard_FirstAvailable] on
[cache].[Scorecard_FirstAvailable].[partnerprimaryorderid] = [Scorecard_EDemand].[partnerprimaryorderid]

WHERE ddate >> <[Parameters].[Parameter 1]>
AND ddate <<= <[Parameters].[Parameter 2]>

-- ===== [10] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
SELECT [Scorecard_FirstAvailable].[Distance] AS [Distance (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[FA Days] AS [FA Days (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[FCP] AS [FCP (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[Mileage Range] AS [Mileage Range (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[RE Date] AS [RE Date (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[fanote] AS [fanote (Scorecard_FirstAvailable)],
  [Scorecard_FirstAvailable].[loadDate] AS [loadDate],
  [Scorecard_FirstAvailable].[partnerid] AS [partnerid],
  [Scorecard_FirstAvailable].[partnerprimaryorderid] AS [partnerprimaryorderid (Scorecard_FirstAvailable)]
FROM [cache].[Scorecard_FirstAvailable] [Scorecard_FirstAvailable]
WHERE [RE Date] >>= <[Parameters].[Parameter 1]>
AND [RE Date] <<= <[Parameters].[Parameter 2]>

-- ===== [11] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada2 =====
SELECT [Location] AS FC,
  [NoteDate] AS [NoteDate],
  count(*) as [Count of LF]
FROM [cache].[Scorecard_LostFreight]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
and notedate <<= <[Parameters].[Parameter 2]>
Group by [Location],[NoteDate]

-- ===== [12] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada =====
SELECT [Scorecard_Reschedules].[LoadDate] AS [LoadDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NOteCode] AS [NOteCode (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[Note] AS [Note (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NoteDate] AS [NoteDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[ServiceProviderID] AS [ServiceProviderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[partnerid] AS [partnerid (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[username] AS [username (Scorecard_Reschedules)]
FROM [cache].[Scorecard_Reschedules] [Scorecard_Reschedules]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
AND [NoteDate] <<= <[Parameters].[Parameter 2]>

-- ===== [13] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada1 =====
SELECT [Scorecard_ServiceFailures].[AccessorialCode] AS [AccessorialCode (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[AccessorialInternalNote] AS [AccessorialInternalNote (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[CreatedDate] AS [CreatedDate],
  [Scorecard_ServiceFailures].[DriverUsername] AS [DriverUsername (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[EventResourceDate] AS [EventResourceDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[LoadDate] AS [LoadDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[ServiceProviderID] AS [ServiceProviderID (Scorecard_ServiceFailures)]
FROM [cache].[Scorecard_ServiceFailures] [Scorecard_ServiceFailures]
WHERE [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>

-- ===== [14] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
SELECT [Timely_Resorces].[Job_Rec_ID] AS [Job_Rec_ID],
  [Timely_Resorces].[Partner_id] AS [Partner_id],
  [Timely_Resorces].[Partner_name] AS [Partner_name],
  [Timely_Resorces].[Zone] AS [Zone],
  [Timely_Resorces].[attempted_date_1] AS [attempted_date_1 (Timely_Resorces)],
  [Timely_Resorces].[attempted_date_2] AS [attempted_date_2 (Timely_Resorces)],
  [Timely_Resorces].[attempted_date_3] AS [attempted_date_3 (Timely_Resorces)],
  [Timely_Resorces].[days_in_disposition_needed] AS [days_in_disposition_needed (Timely_Resorces)],
  [Timely_Resorces].[days_in_resources_needed] AS [days_in_resources_needed (Timely_Resorces)],
  [Timely_Resorces].[delivery_date_scheduled] AS [delivery_date_scheduled (Timely_Resorces)],
  [Timely_Resorces].[dl_zip_code] AS [dl_zip_code (Timely_Resorces)],
  [Timely_Resorces].[fcp] AS [fcp (Timely_Resorces)],
  [Timely_Resorces].[first_available_date_fa] AS [first_available_date_fa (Timely_Resorces)],
  [Timely_Resorces].[is_fan_route] AS [is_fan_route (Timely_Resorces)],
  [Timely_Resorces].[job_control_number] AS [job_control_number (Timely_Resorces)],
  [Timely_Resorces].[offered_date_1] AS [offered_date_1 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_2] AS [offered_date_2 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_3] AS [offered_date_3 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_4] AS [offered_date_4 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_5] AS [offered_date_5 (Timely_Resorces)],
  [Timely_Resorces].[offered_date_6] AS [offered_date_6 (Timely_Resorces)],
  [Timely_Resorces].[order_state] AS [order_state (Timely_Resorces)],
  [Timely_Resorces].[partner_primary_order_id] AS [partner_primary_order_id (Timely_Resorces)],
  [Timely_Resorces].[qty_onboarded] AS [qty_onboarded (Timely_Resorces)],
  [Timely_Resorces].[re_date] AS [re_date (Timely_Resorces)],
  [Timely_Resorces].[reschedule_code] AS [reschedule_code (Timely_Resorces)],
  [Timely_Resorces].[scheduled_on] AS [scheduled_on (Timely_Resorces)],
  [Timely_Resorces].[scheduled_on_timestamp] AS [scheduled_on_timestamp],
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)]
FROM [cache].[Timely_Resorces] [Timely_Resorces]

where[Timely_Resorces].[delivery_date_scheduled] >> <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[delivery_date_scheduled] as date) <<= <[Parameters].[Parameter 2]>
and Zone not in ('ZZ','YY')

-- ===== [15] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

-- ===== [16] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
SELECT 
		[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<< <[Parameters].[Parameter 2]>

		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID], CAST([AddedToTable] as date)

