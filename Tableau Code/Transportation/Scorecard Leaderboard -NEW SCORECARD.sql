-- Custom SQL extracted from Tableau workbook: Scorecard Leaderboard -NEW SCORECARD
-- Project: Transportation   Workbook ID: d519192b-20f0-4ab4-8883-bccb184e82ab
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada3 =====
SELECT [NPS_Data].[Classification] AS [Classification],
  [NPS_Data].[DLActualarrive] AS [DLActualarrive],
  [NPS_Data].[DriverUsername] AS [DriverUsername],
  cast ([NPS_Data].[EventResourceDate] as date) AS [EventResourceDate],
  [NPS_Data].[Jobtype] AS [Jobtype (NPS_Data)],
  [NPS_Data].[Option] AS [Option],
  [NPS_Data].[OrderStatus] AS [OrderStatus],
  [NPS_Data].[PartnerID] AS [PartnerID],
  [NPS_Data].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [NPS_Data].[ServiceLevel] AS [ServiceLevel],
  [NPS_Data].[ServiceProviderID] AS [ServiceProviderID],
  [NPS_Data].PartnerName
FROM [cache].[NPS_Data] [NPS_Data]

where cast (DLActualarrive as date) >>= <[Parameters].[Parameter 1]>
AND cast (DLActualarrive as date) <<= <[Parameters].[Parameter 2]>
AND ServiceProviderID not in ('ZZLCL','AP999')

-- ===== [2] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT DISTINCT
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
  [Scorecard_EDemand].[Jobtype] as [Jobtype],
  [Scorecard_FirstAvailable].[FA Days] as [FA Days]

FROM [cache].[Scorecard_EDemand] [Scorecard_EDemand]

left join [cache].[Scorecard_FirstAvailable] on
[cache].[Scorecard_FirstAvailable].[partnerprimaryorderid] = [Scorecard_EDemand].[partnerprimaryorderid]

WHERE ddate >>= <[Parameters].[Parameter 1]>
AND ddate <<= <[Parameters].[Parameter 2]>

-- ===== [3] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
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
AND CAST([RE Date] as date) <<= <[Parameters].[Parameter 2]>

-- ===== [4] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada2 =====
SELECT [Location] AS FC,
  [NoteDate] AS [NoteDate],
  count(*) as [Count of LF]
FROM [cache].[Scorecard_LostFreight]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
and notedate <<= <[Parameters].[Parameter 2]>
Group by [Location],[NoteDate]

-- ===== [5] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada =====
SELECT [Scorecard_Reschedules].[LoadDate] AS [LoadDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NOteCode] AS [NOteCode (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[Note] AS [Note (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NoteDate] AS [NoteDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[ServiceProviderID] AS [ServiceProviderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[partnerid] AS [partnerid (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[username] AS [username (Scorecard_Reschedules)],
  [spNAME].[SPLongName] as [FCP_NAME] 
FROM [cache].[Scorecard_Reschedules] [Scorecard_Reschedules]
left join [OLD-SQL].tagnet.[dbo].tagnet_AppointmentSPN_ServiceProviders [spNAME]
ON  [Scorecard_Reschedules].[ServiceProviderID] = [spNAME].ServiceProviderID

WHERE CAST([NoteDate] AS DATE) >>= <[Parameters].[Parameter 1]>
AND CAST([NoteDate]  AS DATE)<<= <[Parameters].[Parameter 2]>

-- ===== [6] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada1 =====
SELECT DISTINCT [Scorecard_ServiceFailures].[AccessorialCode] AS [AccessorialCode (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[AccessorialInternalNote] AS [AccessorialInternalNote (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[CreatedDate] AS [CreatedDate],
  [Scorecard_ServiceFailures].[DriverUsername] AS [DriverUsername (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[EventResourceDate] AS [EventResourceDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[ServiceProviderID] AS [ServiceProviderID (Scorecard_ServiceFailures)]
FROM [cache].[Scorecard_ServiceFailures] [Scorecard_ServiceFailures]
WHERE [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>

-- ===== [7] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
SELECT DISTINCT [Timely_Resorces].[Job_Rec_ID] AS [Job_Rec_ID],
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
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)],
  [Timely_Resorces].[Last Miles Distance] as Miles,
  [Timely_Resorces].route as Route,
  [Timely_Resorces].Notecode,
  (case when [Timely_Resorces].OH_notecode is null then 0 else 1 end) [OH],
  (case when [Timely_Resorces].CP is null then 0 else 1 end) [CP],
  [Timely_Resorces].F2,
	case     
	-- Exception Cases.
	        --when [MultiDel] = 1 then 0
		 when Notecode is not null then 0
	         when [OH_Notecode] is not null then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 6
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 0 and 50
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 7
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 51 and 125 
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 15
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 126 and 150
			  then 1
		 -- This is the 'standar logic' of Timely resources, we check for resources based on the mileage.
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 0 and 50 and offered_date_1 is not null and offered_date_2 is not null then 1 --A
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 51 and 75 and offered_date_1 is not null and offered_date_3 is not null then 1 --B
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 76 and 100 and offered_date_1 is not null and offered_date_3 is not null then 1 --C
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 101 and 125 and offered_date_1 is not null and offered_date_3 is not null then 1 --D
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 126 and 150 and offered_date_1 is not null then 1 --E
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 6
			  and zone = 'A'
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 7
			  and zone in ('B','C','D') 
			  then 1
		when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 15
			  and zone in ('E') 
			  then 1
		 when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null then 1
		 when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null then 1
		 --when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
		 --when zone = 'G' and offered_date_1 is not null then 1
		 else 0 END as Timely 
FROM [cache].[Timely_Resorces]  [Timely_Resorces]
INNER JOIN [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_Orders] o
	on o.JobRecID = [Timely_Resorces].[Job_Rec_ID]
INNER JOIN [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_PartnerServiceLevels] s
      ON  s.PartnerID    = o.PartnerID
      AND s.ServiceLevel = o.ServiceLevel
      AND s.ServiceLevelTypeID <<>> 2
where[Timely_Resorces].[scheduled_on] >>= <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[scheduled_on] as date) <<=  <[Parameters].[Parameter 2]>
And [Last Miles Distance] <<= 150
and Zone not in ('ZZ','YY','F','G')

-- ===== [8] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

-- ===== [9] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
SELECT 
		[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<<= <[Parameters].[Parameter 2]>

		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID], CAST([AddedToTable] as date)

-- ===== [10] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada5 =====
SELECT *
FROM dbo.vw_tagnet_BootiesGloves
WHERE
    [DLDate] >>= <[Parameters].[Parameter 1]>
    AND [DLDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)

UNION ALL

SELECT *
FROM dbo.vw_tagnet_BootiesGloves
WHERE
    [PUDate] >>= <[Parameters].[Parameter 1]>
    AND [PUDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)
    AND NOT (
        [DLDate] >>= <[Parameters].[Parameter 1]>
        AND [DLDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)
    )

-- ===== [11] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada3 =====
SELECT [NPS_Data].[Classification] AS [Classification],
  [NPS_Data].[DLActualarrive] AS [DLActualarrive],
  [NPS_Data].[DriverUsername] AS [DriverUsername],
  cast ([NPS_Data].[EventResourceDate] as date) AS [EventResourceDate],
  [NPS_Data].[Jobtype] AS [Jobtype (NPS_Data)],
  [NPS_Data].[Option] AS [Option],
  [NPS_Data].[OrderStatus] AS [OrderStatus],
  [NPS_Data].[PartnerID] AS [PartnerID],
  [NPS_Data].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [NPS_Data].[ServiceLevel] AS [ServiceLevel],
  [NPS_Data].[ServiceProviderID] AS [ServiceProviderID],
  [NPS_Data].PartnerName
FROM [cache].[NPS_Data] [NPS_Data]

where cast (DLActualarrive as date) >>= <[Parameters].[Parameter 1]>
AND cast (DLActualarrive as date) <<= <[Parameters].[Parameter 2]>
AND ServiceProviderID not in ('ZZLCL','AP999')

-- ===== [12] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT DISTINCT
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
  [Scorecard_EDemand].[Jobtype] as [Jobtype],
  [Scorecard_FirstAvailable].[FA Days] as [FA Days]

FROM [cache].[Scorecard_EDemand] [Scorecard_EDemand]

left join [cache].[Scorecard_FirstAvailable] on
[cache].[Scorecard_FirstAvailable].[partnerprimaryorderid] = [Scorecard_EDemand].[partnerprimaryorderid]

WHERE ddate >>= <[Parameters].[Parameter 1]>
AND ddate <<= <[Parameters].[Parameter 2]>

-- ===== [13] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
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
AND CAST([RE Date] as date) <<= <[Parameters].[Parameter 2]>

-- ===== [14] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada2 =====
SELECT [Location] AS FC,
  [NoteDate] AS [NoteDate],
  count(*) as [Count of LF]
FROM [cache].[Scorecard_LostFreight]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
and notedate <<= <[Parameters].[Parameter 2]>
Group by [Location],[NoteDate]

-- ===== [15] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada =====
SELECT [Scorecard_Reschedules].[LoadDate] AS [LoadDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NOteCode] AS [NOteCode (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[Note] AS [Note (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NoteDate] AS [NoteDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[ServiceProviderID] AS [ServiceProviderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[partnerid] AS [partnerid (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[username] AS [username (Scorecard_Reschedules)],
  [spNAME].[SPLongName] as [FCP_NAME] 
FROM [cache].[Scorecard_Reschedules] [Scorecard_Reschedules]
left join [OLD-SQL].tagnet.[dbo].tagnet_AppointmentSPN_ServiceProviders [spNAME]
ON  [Scorecard_Reschedules].[ServiceProviderID] = [spNAME].ServiceProviderID

WHERE CAST([NoteDate] AS DATE) >>= <[Parameters].[Parameter 1]>
AND CAST([NoteDate]  AS DATE)<<= <[Parameters].[Parameter 2]>

-- ===== [16] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada1 =====
SELECT DISTINCT [Scorecard_ServiceFailures].[AccessorialCode] AS [AccessorialCode (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[AccessorialInternalNote] AS [AccessorialInternalNote (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[CreatedDate] AS [CreatedDate],
  [Scorecard_ServiceFailures].[DriverUsername] AS [DriverUsername (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[EventResourceDate] AS [EventResourceDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[ServiceProviderID] AS [ServiceProviderID (Scorecard_ServiceFailures)]
FROM [cache].[Scorecard_ServiceFailures] [Scorecard_ServiceFailures]
WHERE [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>

-- ===== [17] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
SELECT DISTINCT [Timely_Resorces].[Job_Rec_ID] AS [Job_Rec_ID],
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
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)],
  [Timely_Resorces].[Last Miles Distance] as Miles,
  [Timely_Resorces].route as Route,
  [Timely_Resorces].Notecode,
  (case when [Timely_Resorces].OH_notecode is null then 0 else 1 end) [OH],
  (case when [Timely_Resorces].CP is null then 0 else 1 end) [CP],
  [Timely_Resorces].F2,
	case     
	-- Exception Cases.
	        --when [MultiDel] = 1 then 0
		 when Notecode is not null then 0
	         when [OH_Notecode] is not null then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 6
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 0 and 50
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 7
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 51 and 125 
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 15
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 126 and 150
			  then 1
		 -- This is the 'standar logic' of Timely resources, we check for resources based on the mileage.
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 0 and 50 and offered_date_1 is not null and offered_date_2 is not null then 1 --A
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 51 and 75 and offered_date_1 is not null and offered_date_3 is not null then 1 --B
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 76 and 100 and offered_date_1 is not null and offered_date_3 is not null then 1 --C
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 101 and 125 and offered_date_1 is not null and offered_date_3 is not null then 1 --D
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 126 and 150 and offered_date_1 is not null then 1 --E
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 6
			  and zone = 'A'
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 7
			  and zone in ('B','C','D') 
			  then 1
		when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 15
			  and zone in ('E') 
			  then 1
		 when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null then 1
		 when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null then 1
		 --when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
		 --when zone = 'G' and offered_date_1 is not null then 1
		 else 0 END as Timely 
FROM [cache].[Timely_Resorces]  [Timely_Resorces]
INNER JOIN [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_Orders] o
	on o.JobRecID = [Timely_Resorces].[Job_Rec_ID]
INNER JOIN [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_PartnerServiceLevels] s
      ON  s.PartnerID    = o.PartnerID
      AND s.ServiceLevel = o.ServiceLevel
      AND s.ServiceLevelTypeID <<>> 2
where[Timely_Resorces].[scheduled_on] >>= <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[scheduled_on] as date) <<=  <[Parameters].[Parameter 2]>
And [Last Miles Distance] <<= 150
and Zone not in ('ZZ','YY','F','G')

-- ===== [18] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

-- ===== [19] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada5 =====
SELECT *
FROM dbo.vw_tagnet_BootiesGloves
WHERE
    [DLDate] >>= <[Parameters].[Parameter 1]>
    AND [DLDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)

UNION ALL

SELECT *
FROM dbo.vw_tagnet_BootiesGloves
WHERE
    [PUDate] >>= <[Parameters].[Parameter 1]>
    AND [PUDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)
    AND NOT (
        [DLDate] >>= <[Parameters].[Parameter 1]>
        AND [DLDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)
    )

-- ===== [20] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
SELECT 
		[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<<= <[Parameters].[Parameter 2]>

		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID], CAST([AddedToTable] as date)

-- ===== [21] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada3 =====
SELECT [NPS_Data].[Classification] AS [Classification],
  [NPS_Data].[DLActualarrive] AS [DLActualarrive],
  [NPS_Data].[DriverUsername] AS [DriverUsername],
  cast ([NPS_Data].[EventResourceDate] as date) AS [EventResourceDate],
  [NPS_Data].[Jobtype] AS [Jobtype (NPS_Data)],
  [NPS_Data].[Option] AS [Option],
  [NPS_Data].[OrderStatus] AS [OrderStatus],
  [NPS_Data].[PartnerID] AS [PartnerID],
  [NPS_Data].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [NPS_Data].[ServiceLevel] AS [ServiceLevel],
  [NPS_Data].[ServiceProviderID] AS [ServiceProviderID],
  [NPS_Data].PartnerName
FROM [cache].[NPS_Data] [NPS_Data]

where cast (DLActualarrive as date) >>= <[Parameters].[Parameter 1]>
AND cast (DLActualarrive as date) <<= <[Parameters].[Parameter 2]>
AND ServiceProviderID not in ('ZZLCL','AP999')

-- ===== [22] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT DISTINCT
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
  [Scorecard_EDemand].[Jobtype] as [Jobtype],
  [Scorecard_FirstAvailable].[FA Days] as [FA Days]

FROM [cache].[Scorecard_EDemand] [Scorecard_EDemand]

left join [cache].[Scorecard_FirstAvailable] on
[cache].[Scorecard_FirstAvailable].[partnerprimaryorderid] = [Scorecard_EDemand].[partnerprimaryorderid]

WHERE ddate >>= <[Parameters].[Parameter 1]>
AND ddate <<= <[Parameters].[Parameter 2]>

-- ===== [23] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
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
AND CAST([RE Date] as date) <<= <[Parameters].[Parameter 2]>

-- ===== [24] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada2 =====
SELECT [Location] AS FC,
  [NoteDate] AS [NoteDate],
  count(*) as [Count of LF]
FROM [cache].[Scorecard_LostFreight]
WHERE [NoteDate] >>= <[Parameters].[Parameter 1]>
and notedate <<= <[Parameters].[Parameter 2]>
Group by [Location],[NoteDate]

-- ===== [25] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada =====
SELECT [Scorecard_Reschedules].[LoadDate] AS [LoadDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NOteCode] AS [NOteCode (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[Note] AS [Note (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[NoteDate] AS [NoteDate (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[ServiceProviderID] AS [ServiceProviderID (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[partnerid] AS [partnerid (Scorecard_Reschedules)],
  [Scorecard_Reschedules].[username] AS [username (Scorecard_Reschedules)],
  [spNAME].[SPLongName] as [FCP_NAME] 
FROM [cache].[Scorecard_Reschedules] [Scorecard_Reschedules]
left join [OLD-SQL].tagnet.[dbo].tagnet_AppointmentSPN_ServiceProviders [spNAME]
ON  [Scorecard_Reschedules].[ServiceProviderID] = [spNAME].ServiceProviderID

WHERE CAST([NoteDate] AS DATE) >>= <[Parameters].[Parameter 1]>
AND CAST([NoteDate]  AS DATE)<<= <[Parameters].[Parameter 2]>

-- ===== [26] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada1 =====
SELECT DISTINCT [Scorecard_ServiceFailures].[AccessorialCode] AS [AccessorialCode (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[AccessorialInternalNote] AS [AccessorialInternalNote (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[CreatedDate] AS [CreatedDate],
  [Scorecard_ServiceFailures].[DriverUsername] AS [DriverUsername (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[EventResourceDate] AS [EventResourceDate (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID (Scorecard_ServiceFailures)],
  [Scorecard_ServiceFailures].[ServiceProviderID] AS [ServiceProviderID (Scorecard_ServiceFailures)]
FROM [cache].[Scorecard_ServiceFailures] [Scorecard_ServiceFailures]
WHERE [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>

-- ===== [27] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
SELECT DISTINCT [Timely_Resorces].[Job_Rec_ID] AS [Job_Rec_ID],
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
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)],
  [Timely_Resorces].[Last Miles Distance] as Miles,
  [Timely_Resorces].route as Route,
  [Timely_Resorces].Notecode,
  (case when [Timely_Resorces].OH_notecode is null then 0 else 1 end) [OH],
  (case when [Timely_Resorces].CP is null then 0 else 1 end) [CP],
  [Timely_Resorces].F2,
	case     
	-- Exception Cases.
	        --when [MultiDel] = 1 then 0
		 when Notecode is not null then 0
	         when [OH_Notecode] is not null then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 6
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 0 and 50
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 7
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 51 and 125 
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 15
			  and dl_zip_code in (select [Zipcode] from cache.miles_zips)
			  and [Last Miles Distance] between 126 and 150
			  then 1
		 -- This is the 'standar logic' of Timely resources, we check for resources based on the mileage.
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 0 and 50 and offered_date_1 is not null and offered_date_2 is not null then 1 --A
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 51 and 75 and offered_date_1 is not null and offered_date_3 is not null then 1 --B
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 76 and 100 and offered_date_1 is not null and offered_date_3 is not null then 1 --C
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 101 and 125 and offered_date_1 is not null and offered_date_3 is not null then 1 --D
		 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 126 and 150 and offered_date_1 is not null then 1 --E
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 6
			  and zone = 'A'
			  then 1
		 when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 7
			  and zone in ('B','C','D') 
			  then 1
		when FLOOR (cache.fn_diff_business_days([Timely_Resorces].[scheduled_on],[Timely_Resorces].[delivery_date_scheduled])) <<= 15
			  and zone in ('E') 
			  then 1
		 when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null then 1
		 when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null then 1
		 when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null then 1
		 --when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
		 --when zone = 'G' and offered_date_1 is not null then 1
		 else 0 END as Timely 
FROM [cache].[Timely_Resorces]  [Timely_Resorces]
INNER JOIN [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_Orders] o
	on o.JobRecID = [Timely_Resorces].[Job_Rec_ID]
INNER JOIN [OLD-SQL].[tagnet].[dbo].[tagnet_AppointmentSPN_PartnerServiceLevels] s
      ON  s.PartnerID    = o.PartnerID
      AND s.ServiceLevel = o.ServiceLevel
      AND s.ServiceLevelTypeID <<>> 2
where[Timely_Resorces].[scheduled_on] >>= <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[scheduled_on] as date) <<=  <[Parameters].[Parameter 2]>
And [Last Miles Distance] <<= 150
and Zone not in ('ZZ','YY','F','G')

-- ===== [28] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

-- ===== [29] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada5 =====
SELECT *
FROM dbo.vw_tagnet_BootiesGloves
WHERE
    [DLDate] >>= <[Parameters].[Parameter 1]>
    AND [DLDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)

UNION ALL

SELECT *
FROM dbo.vw_tagnet_BootiesGloves
WHERE
    [PUDate] >>= <[Parameters].[Parameter 1]>
    AND [PUDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)
    AND NOT (
        [DLDate] >>= <[Parameters].[Parameter 1]>
        AND [DLDate] << DATEADD(day, 1, <[Parameters].[Parameter 2]>)
    )

-- ===== [30] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
SELECT 
		[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<<= <[Parameters].[Parameter 2]>

		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID], CAST([AddedToTable] as date)

