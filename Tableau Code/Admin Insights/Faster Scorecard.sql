-- Custom SQL extracted from Tableau workbook: Faster Scorecard
-- Project: Admin Insights   Workbook ID: 395397ba-923d-42b1-83c1-34e6fef240bc
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Reschedules | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
isnull(count(re.serviceproviderID),0) as CountofReschedules,
deliveries.deliveries,
1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) as ReschedulesPercentage,
CASE WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) << 0.9750 THEN 1 
    WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) BETWEEN 0.9750 AND 0.979 THEN 2
    WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) BETWEEN 0.98 AND  0.9849 THEN 3
    WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) BETWEEN 0.9850 AND 0.989 THEN 4
    ELSE 5 END AS ReschedulesScore
 from cache.fc12regions fcp
 left join (select * from cache.Scorecard_Reschedules where [NoteDate] >>= <[Parameters].[Parameter 1]>
AND [NoteDate] <<= <[Parameters].[Parameter 2]>)  re on fcp.FC1 = re.ServiceProviderID
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
group by FC1, Region, deliveries

-- ===== [2] Data source: Reschedules | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
isnull(count(re.serviceproviderID),0) as CountofReschedules,
deliveries.deliveries,
1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) as ReschedulesPercentage,
CASE WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) << 0.9750 THEN 1 
    WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) BETWEEN 0.9750 AND 0.979 THEN 2
    WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) BETWEEN 0.98 AND  0.9849 THEN 3
    WHEN  1 - (cast(count(re.serviceproviderID) as float)/(deliveries.deliveries)) BETWEEN 0.9850 AND 0.989 THEN 4
    ELSE 5 END AS ReschedulesScore
 from cache.fc12regions fcp
 left join (select * from cache.Scorecard_Reschedules where [NoteDate] >>= <[Parameters].[Parameter 1]>
AND [NoteDate] <<= <[Parameters].[Parameter 2]>)  re on fcp.FC1 = re.ServiceProviderID
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
group by FC1, Region, deliveries

-- ===== [3] Data source: LF | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
isnull(count(lf.notecode),0) as LFCode,
deliveries.deliveries,
1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) as ReschedulesPercentage,
CASE WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) << 0.98 THEN 1 
    WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) BETWEEN 0.98 AND 0.989 THEN 2
    WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) BETWEEN 0.99 AND  0.9949 THEN 3
    WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) BETWEEN 0.9950 AND 0.999 THEN 4
    ELSE 5 END AS LFScore
 from cache.fc12regions fcp
 left join (select * from cache.Scorecard_LostFreight where [NoteDate] >>= <[Parameters].[Parameter 1]>
AND [NoteDate] <<= <[Parameters].[Parameter 2]>)  lf on fcp.FC1 = lf.[Location]
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
group by FC1, Region, deliveries

-- ===== [4] Data source: LF | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
isnull(count(lf.notecode),0) as LFCode,
deliveries.deliveries,
1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) as ReschedulesPercentage,
CASE WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) << 0.98 THEN 1 
    WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) BETWEEN 0.98 AND 0.989 THEN 2
    WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) BETWEEN 0.99 AND  0.9949 THEN 3
    WHEN  1 - (cast(count(lf.notecode) as float)/(deliveries.deliveries)) BETWEEN 0.9950 AND 0.999 THEN 4
    ELSE 5 END AS LFScore
 from cache.fc12regions fcp
 left join (select * from cache.Scorecard_LostFreight where [NoteDate] >>= <[Parameters].[Parameter 1]>
AND [NoteDate] <<= <[Parameters].[Parameter 2]>)  lf on fcp.FC1 = lf.[Location]
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
group by FC1, Region, deliveries

-- ===== [5] Data source: SF | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
deliveries.deliveries,
COUNT(CASE WHEN SF.AccessorialCode = 'NC' THEN 1 END) AS NC,
COUNT(CASE WHEN SF.AccessorialCode = 'DS' then 1 end) as DS,
COUNT(case when sf.AccessorialCode = 'SF' then 1 end) as SF,
count(sf.accessorialcode) as TotalSF,
1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) as ReschedulesPercentage,
CASE WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) << 0.9850 THEN 1 
    WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) BETWEEN 0.9850 AND 0.9874 THEN 2
    WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) BETWEEN 0.9875 AND  0.989 THEN 3
    WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) BETWEEN 0.99 AND 0.9949 THEN 4
    ELSE 5 END AS SFScore
 from cache.fc12regions fcp
 left join (select * from cache.Scorecard_ServiceFailures where [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>)  sf on fcp.FC1 = sf.[ServiceProviderID]
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
group by FC1, Region, deliveries

-- ===== [6] Data source: SF | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
deliveries.deliveries,
COUNT(CASE WHEN SF.AccessorialCode = 'NC' THEN 1 END) AS NC,
COUNT(CASE WHEN SF.AccessorialCode = 'DS' then 1 end) as DS,
COUNT(case when sf.AccessorialCode = 'SF' then 1 end) as SF,
count(sf.accessorialcode) as TotalSF,
1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) as ReschedulesPercentage,
CASE WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) << 0.9850 THEN 1 
    WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) BETWEEN 0.9850 AND 0.9874 THEN 2
    WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) BETWEEN 0.9875 AND  0.989 THEN 3
    WHEN  1 - (cast(count(sf.accessorialcode) as float)/(deliveries.deliveries)) BETWEEN 0.99 AND 0.9949 THEN 4
    ELSE 5 END AS SFScore
 from cache.fc12regions fcp
 left join (select * from cache.Scorecard_ServiceFailures where [CreatedDate] >>= <[Parameters].[Parameter 1]>
AND [CreatedDate] <<= <[Parameters].[Parameter 2]>)  sf on fcp.FC1 = sf.[ServiceProviderID]
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
group by FC1, Region, deliveries

-- ===== [7] Data source: TPS | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
deliveries.deliveries,
tps.pprdays,
CASE WHEN PPRDays >> 3.1 THEN 1 
    WHEN  PPRDays BETWEEN 2.1 AND 3.1 THEN 2
    WHEN  PPRDays BETWEEN 1.1 AND  2.1 THEN 3
    WHEN  PPRDays BETWEEN 1 AND 1.1 THEN 4
    ELSE 5 END AS TPSScore
 from cache.fc12regions fcp
 left join (SELECT 
		[ServiceProviderID] [FC],
		--CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<<= <[Parameters].[Parameter 2]>
		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 
        'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID]--, CAST([AddedToTable] as date)
        ) tps on fcp.fc1 = tps.fc
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
--group by FC1, Region, deliveries

-- ===== [8] Data source: TPS | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
deliveries.deliveries,
tps.pprdays,
CASE WHEN PPRDays >> 3.1 THEN 1 
    WHEN  PPRDays BETWEEN 2.1 AND 3.1 THEN 2
    WHEN  PPRDays BETWEEN 1.1 AND  2.1 THEN 3
    WHEN  PPRDays BETWEEN 1 AND 1.1 THEN 4
    ELSE 5 END AS TPSScore
 from cache.fc12regions fcp
 left join (SELECT 
		[ServiceProviderID] [FC],
		--CAST([AddedToTable] as date) [ddate],
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [dbo].[tagnet_reporting_PerfectPartner]

		WHERE CAST([AddedToTable] as date)>>= <[Parameters].[Parameter 1]>
                AND CAST([AddedToTable] as date)<<= <[Parameters].[Parameter 2]>
		AND (Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 
        'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(Orderstatus, 16) = 'Resources Needed')
		GROUP BY [ServiceProviderID]--, CAST([AddedToTable] as date)
        ) tps on fcp.fc1 = tps.fc
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where deliveries is not null
--group by FC1, Region, deliveries

-- ===== [9] Data source: eDemand | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
deliveries.deliveries,
SUM(eDemand.Edemand) as TotalEdemand,
cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) as '%eDemand',
cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans) as '%OFD',
cast(sum(edemand.precall) as float) /SUM(edemand.deliveries) as 'Precall %',
(
cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + 
cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans)
)/2 as 'Summary%',

CASE WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 << 0.90 THEN 1 
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.90 AND 0.92 THEN 2
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.92 AND  0.96 THEN 3
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.96 AND 0.98 THEN 4
    ELSE 5 END AS EdemandScore
 from cache.fc12regions fcp
 left join (select edemand.*, fa.[FA Days] from cache.Scorecard_EDemand edemand
            left join [cache].[Scorecard_FirstAvailable] fa on fa.[partnerprimaryorderid] = edemand.[partnerprimaryorderid]
             where [ddate] >>= <[Parameters].[Parameter 1]>
AND [ddate] <<= <[Parameters].[Parameter 2]>)  edemand on fcp.FC1 = edemand.[FC]
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where edemand.deliveries is not null
group by FC1, Region, deliveries.deliveries

-- ===== [10] Data source: eDemand | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
deliveries.deliveries,
SUM(eDemand.Edemand) as TotalEdemand,
cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) as '%eDemand',
cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans) as '%OFD',
cast(sum(edemand.precall) as float) /SUM(edemand.deliveries) as 'Precall %',
(
cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + 
cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans)
)/2 as 'Summary%',

CASE WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 << 0.90 THEN 1 
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.90 AND 0.92 THEN 2
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.92 AND  0.96 THEN 3
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.96 AND 0.98 THEN 4
    ELSE 5 END AS EdemandScore
 from cache.fc12regions fcp
 left join (select edemand.*, fa.[FA Days] from cache.Scorecard_EDemand edemand
            left join [cache].[Scorecard_FirstAvailable] fa on fa.[partnerprimaryorderid] = edemand.[partnerprimaryorderid]
             where [ddate] >>= <[Parameters].[Parameter 1]>
AND [ddate] <<= <[Parameters].[Parameter 2]>)  edemand on fcp.FC1 = edemand.[FC]
    left join (select serviceproviderID, sum(numberofdeliveries) as deliveries 
    from cache.Scorecard_DeliveryCounts where DeliveryDate >>= <[Parameters].[Parameter 1]>
    AND [DeliveryDate] <<= <[Parameters].[Parameter 2]> group by ServiceProviderID) deliveries on fcp.FC1 = deliveries.ServiceProviderID
where edemand.deliveries is not null
group by FC1, Region, deliveries.deliveries

-- ===== [11] Data source: Custom SQL Query (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
COUNT(tr.partner_primary_order_id) as OrdersScheduledOn,
SUM(tr.timely) as Hastimely,
cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) as percentageoforders,
CASE WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.95 THEN 5
WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.90 THEN 4
WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.85 THEN 3
WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.80 THEN 2
else 1 end as TimelyScore
/* CASE WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 << 0.90 THEN 1 
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.90 AND 0.92 THEN 2
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.92 AND  0.96 THEN 3
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.96 AND 0.98 THEN 4
    ELSE 5 END AS EdemandScore */
 from cache.fc12regions fcp
 left join (SELECT *,
 case when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null and offered_date_3 is not null and offered_date_4 is not null then 1 
when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
when zone = 'G' and offered_date_1 is not null and offered_date_3 is not null then 1
else 0 END as Timely FROM [cache].[Timely_Resorces]
WHERE [scheduled_on] >>= <[Parameters].[Parameter 1]>
AND CAST([scheduled_on] as date) <<= <[Parameters].[Parameter 2]>)  TR on fcp.FC1 = TR.[FCP]

group by FC1, Region

-- ===== [12] Data source: Custom SQL Query (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
select [FC1] as FCP,
[Region],
COUNT(tr.partner_primary_order_id) as OrdersScheduledOn,
SUM(tr.timely) as Hastimely,
cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) as percentageoforders,
CASE WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.95 THEN 5
WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.90 THEN 4
WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.85 THEN 3
WHEN cast (SUM(tr.timely) as float) / COUNT(tr.partner_primary_order_id) >>= 0.80 THEN 2
else 1 end as TimelyScore
/* CASE WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 << 0.90 THEN 1 
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.90 AND 0.92 THEN 2
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.92 AND  0.96 THEN 3
    WHEN  (cast(SUM(eDemand.Edemand) as float)/SUM(edemand.deliveries) + cast(sum(eDemand.ofdscans) as float)  / sum(edemand.ExpectedScans))/2 BETWEEN 0.96 AND 0.98 THEN 4
    ELSE 5 END AS EdemandScore */
 from cache.fc12regions fcp
 left join (SELECT *,
 case when zone = 'A' and offered_date_1 is not null and offered_date_2 is not null and offered_date_3 is not null and offered_date_4 is not null then 1 
when zone = 'B' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'C' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'D' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'E' and offered_date_1 is not null and offered_date_3 is not null and offered_date_5 is not null then 1
when zone = 'F' and offered_date_1 is not null and offered_date_3 is not null then 1
when zone = 'G' and offered_date_1 is not null and offered_date_3 is not null then 1
else 0 END as Timely FROM [cache].[Timely_Resorces]
WHERE [scheduled_on] >>= <[Parameters].[Parameter 1]>
AND CAST([scheduled_on] as date) <<= <[Parameters].[Parameter 2]>)  TR on fcp.FC1 = TR.[FCP]

group by FC1, Region

