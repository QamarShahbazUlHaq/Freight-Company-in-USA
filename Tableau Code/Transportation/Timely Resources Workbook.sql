-- Custom SQL extracted from Tableau workbook: Timely Resources Workbook
-- Project: Transportation   Workbook ID: b729fec1-b8f4-43b8-aae0-3530855a2920
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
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

-- ===== [2] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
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
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)],
  [Timely_Resorces].[Last Miles Distance] as Miles,
  [Timely_Resorces].route as Route,
  [Timely_Resorces].Notecode,
  [Timely_Resorces].Only_RE_date [Only RE date],
  [Timely_Resorces].Only_IS_date [Only IS date],
  [Timely_Resorces].[scheduled_on_timestamp] AS [timestamp],

case     when [Timely_Resorces].Notecode is not null then 0
         when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 0 and 50 and offered_date_1 is not null and offered_date_2 is not null and offered_date_3 is not null and offered_date_4 is not null then 1 --A
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 51 and 75 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --B
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 76 and 100 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --C
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 101 and 125 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --D
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 126 and 150 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --E
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 151 and 175 and offered_date_1 is not null and offered_date_3 is not null then 1 --F
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 176 and 200 and offered_date_1 is not null and offered_date_3 is not null then 1 --G
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 201 and 225 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --H
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 226 and 250 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --I
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 251 and 275 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --J
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 276 and 300 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --K
 
	 when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null and offered_date_3 is not null and offered_date_4 is not null then 1
	 when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
	 when zone = 'G' and offered_date_1 is not null and offered_date_3 is not null then 1
 
	 else 0 END as Timely 
FROM [cache].[Timely_Resorces] [Timely_Resorces]

where[Timely_Resorces].[scheduled_on] >>= <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[scheduled_on] as date) <<= <[Parameters].[Parameter 2]>
And [Last Miles Distance] <<= 150
and Zone not in ('ZZ','YY','F','G')

-- ===== [3] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

-- ===== [4] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query7 =====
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

-- ===== [5] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Consulta SQL personalizada4 =====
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
  [Timely_Resorces].[total_days_re_to_schedule] AS [total_days_re_to_schedule (Timely_Resorces)],
  [Timely_Resorces].[Last Miles Distance] as Miles,
  [Timely_Resorces].route as Route,
  [Timely_Resorces].Notecode,
  [Timely_Resorces].Only_RE_date [Only RE date],
  [Timely_Resorces].Only_IS_date [Only IS date],
  [Timely_Resorces].[scheduled_on_timestamp] AS [timestamp],

case     when [Timely_Resorces].Notecode is not null then 0
         when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 0 and 50 and offered_date_1 is not null and offered_date_2 is not null and offered_date_3 is not null and offered_date_4 is not null then 1 --A
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 51 and 75 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --B
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 76 and 100 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --C
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 101 and 125 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --D
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 126 and 150 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --E
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 151 and 175 and offered_date_1 is not null and offered_date_3 is not null then 1 --F
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 176 and 200 and offered_date_1 is not null and offered_date_3 is not null then 1 --G
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 201 and 225 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --H
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 226 and 250 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --I
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 251 and 275 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --J
	 when dl_zip_code in (select [Zipcode] from cache.miles_zips) and [Last Miles Distance] between 276 and 300 and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1 --K
 
	 when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null and offered_date_3 is not null and offered_date_4 is not null then 1
	 when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
	 when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
	 when zone = 'G' and offered_date_1 is not null and offered_date_3 is not null then 1
 
	 else 0 END as Timely 
FROM [cache].[Timely_Resorces] [Timely_Resorces]

where[Timely_Resorces].[scheduled_on] >>= <[Parameters].[Parameter 1]>
and cast ([Timely_Resorces].[scheduled_on] as date) <<= <[Parameters].[Parameter 2]>
And [Last Miles Distance] <<= 150
and Zone not in ('ZZ','YY','F','G')

-- ===== [6] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
select DeliveryDate, serviceproviderID, sum(numberofdeliveries) as deliveries
from cache.Scorecard_deliverycounts
WHERE [DeliveryDate] >>= <[Parameters].[Parameter 1]>
AND [DeliveryDate] <<= <[Parameters].[Parameter 2]>
group by deliverydate, ServiceProviderID

