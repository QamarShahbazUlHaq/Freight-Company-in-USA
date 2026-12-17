-- Custom SQL extracted from Tableau workbook: Scorecard Underlying Data - NEW SCORECARD
-- Project: Transportation   Workbook ID: 1a1f7b3e-0db0-43f1-b5dc-fce82ef143c0
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query5 =====
SELECT  ton.username, spn.ServiceProviderID, NOteCode, NoteDate,ord.partnerid, ton.PartnerPrimaryOrderID, Note FROM tagnet_AppointmentSPN_OrderNotes ton 
INNER JOIN tagnet_UserSPN2ServiceProviderID spn on spn.username = ton.username
inner join tagnet_AppointmentSPN_Orders ord on ord.partnerprimaryorderid = ton.partnerprimaryorderid
WHERE NoteCode IN ('SR', 'TB', 'FF') -- FF Freight not Found, OH - Over DOT Hours
AND NoteDate >>= <[Parameters].[Parameter 1]>
AND NoteDate << <[Parameters].[Parameter 2]>

-- ===== [2] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
SELECT
		fc.ServiceProviderID [FC],
                ord.partnerid,
		notes.partnerprimaryorderid,
		--CAST(notes.notedate as date) [ddate],
		--COUNT(notes.PartnerPrimaryOrderID) [LFcodes]
		lfcnt.cntofLF [Cnt of LF]
		from dbo.tagnet_appointmentSPN_OrderNotes notes
                join dbo.tagnet_AppointmentSPN_Orders ord on ord.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID 
		OUTER APPLY (SELECT ord.serviceproviderid  
		FROM dbo.tagnet_AppointmentSPN_Orders ord 
		where ord.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID 
		and ord.jobtype= 'Delivery'
		  AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)) FC
		outer apply(select isnull(count(note.PartnerPrimaryOrderID),0) [cntofLF], note.notecode
		from dbo.tagnet_appointmentSPN_OrderNotes note
		where note.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
		and note.NoteCode = 'LF'
		group by note.notecode) lfcnt
		--where notes.notecode = 'LF'and 
		where CAST(notes.notedate as date) >>= <[Parameters].[Parameter 1]>
		AND cast(notes.notedate as date) <<= <[Parameters].[Parameter 2]>
                and notes.notecode = 'LF'
	
		GROUP BY fc.ServiceProviderID, ord.partnerid, lfcnt.cntofLF, notes.partnerprimaryorderid
                
		--order by fc.ServiceProviderID

-- ===== [3] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query4 =====
SELECT distinct tao.PartnerPrimaryOrderID, AccessorialCode, AccessorialInternalNote, notes.notecode, ord.partnerid
, tao.EventResourceDate, tao.DriverUsername, tao.ServiceProviderID
 FROM tagnet_AppointmentSPN_OrderAccessorials occ 
inner join dbo.tagnet_appointmentSPN_Orders ord on ord.jobrecid = occ.jobrecid 
INNER JOIN tagnet_AppointmentDispatchSPN_OrderInfo tao on tao.JobRecID = occ.JobRecID
outer apply (select * from dbo.tagnet_appointmentSPN_OrderNotes notes where notes.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
and notes.NoteCode in ('NC', 'DS')) notes
WHERE (occ.AccessorialCode = 'Service Failure' or notes.NoteCode in ('NC', 'DS'))
AND occ.CreatedDate >>= <[Parameters].[Parameter 1]>
AND occ.CreatedDate << <[Parameters].[Parameter 2]>

-- ===== [4] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query6 =====
select

orders.partnerid,
orders.serviceproviderid [FCP],
orders.partnerprimaryorderid,
--poh.DateAdded,
note.fanote,
re.[NoteDate] [RE Date],
miles.Distance,
dbo.Parker_GetWeekDayDiff(re.NoteDate, note.fanote) [FA Days],
case when 0 << miles.distance and  miles.Distance <<= 50 then '0-50' else '51-150+' end [Mileage Range]

from tagnet_AppointmentSPN_Orders orders
--join tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID



outer apply (SELECT top 1 PartnerPrimaryOrderID, NoteCode, NoteDate
    FROM dbo.tagnet_AppointmentSPN_OrderNotes ORDN
    WHERE Notecode in ('RE','IS')
    AND ordn.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID) re
    


	outer apply ( select (fa.FADate) fanote

from tagnet_AppointmentSPN_FADate fa

where fa.partnerprimaryorderid = orders.PartnerPrimaryOrderID
) note


 outer apply (Select top 1
    Distance
FROM tagnet_Geo_Zipcode2Zone z2z
    INNER JOIN tagnet_Geo_Zipcode2RouteSPN z2r on z2r.Zipcode = orders.DLZipcode
        AND z2r.IsActiveForNewWork = 1
    INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID
WHERE
z2z.Destination_Zipcode = orders.DLZipcode
    AND z2z.Origin_Zipcode = spn.SPPhysicalZip
    and z2z.PartnerID = 2
 ) miles

where orders.JobType IN('Delivery')
AND OrderState NOT IN (10,50,82)
and re.NoteDate >>= <[Parameters].[Parameter 1]>
and re.NoteDate <<= <[Parameters].[Parameter 2]>
and note.fanote is not null

  AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

group by 
orders.partnerid,
orders.serviceproviderid,
orders.partnerprimaryorderid,
note.fanote,
re.NoteDate,
miles.Distance

-- ===== [5] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT
	CAST(a.EventDate as date) [ddate], 
	a.ServiceProviderID [FC], 
	COUNT(c.PartnerPrimaryOrderID) [Deliveries], 
	c.partnerprimaryorderid,
        c.partnerid,
	SUM((CASE WHEN (d.eDEMANDResponse IS NULL AND e.JobRecID IS NULL)  THEN 0  else 1 end)) as 'eDemand' ,
	SUM(CASE WHEN jobtype = 'pickup' THEN 0 ELSE DLSCANS.scanned END) [OFDscans],
	SUM(CASE WHEN jobtype = 'pickup' THEN 0 ELSE onb.onb END) [ExpectedScans],
	pc.PartnerPrimaryOrderID as [Orders With Precall],
	pc.Precall
           
	FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
   		INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b on a.[ResourceID] = b.[ResourceID] 
   		INNER Join [dbo].[tagnet_AppointmentSPN_Orders] c on b.JobRecID = c.JobRecID
   		LEFT JOIN [tagnet].[dbo].[tagnet_AppointmentSPN_eDEMANDResponses] d on b.JobRecID = d.JobRecID
   	


   		OUTER APPLY( SELECT top 1 * FROM [tagnet].[dbo].[tagnet_AppointmentSPN_eDEMANDSurveys] x WHERE x.JobRecID = b.JobRecID) e

   		OUTER APPLY (SELECT COUNT( DISTINCT ome.MovementItem) scanned
                   		FROM dbo.tagNET_appointmentSPN_Orders ord
                   		     LEFT JOIN dbo.tagnet_AppointmentSPN_OrderMovementEvents ome ON ome.JobRecID = ord.JobRecID
                   		WHERE 1=1
                              AND ord.PartnerID = c.PartnerID
							  AND ord.partnerprimaryorderid = c.partnerprimaryorderid
							  AND ord.JobType IN ('DELIVERY')
                   		      AND ome.MovementCode = 'OutForDelivery'
                   		) DLSCANS

   		OUTER APPLY (SELECT SUM(pfi.QuantityOnboarded) onb
                   		FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi 
                   		WHERE 1=1 
							AND pfi.PartnerID = c.PartnerID
							AND pfi.partnerprimaryorderid = c.partnerprimaryorderid
                   		) onb

		outer apply (select isnull(count(distinct notes.partnerprimaryorderid),0) Precall, notes.PartnerPrimaryOrderID
						from dbo.tagnet_appointmentSPN_OrderNotes notes
						where c.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
						and notes.notecode = 'PC'
						group by notes.PartnerPrimaryOrderID
						
		)PC

	WHERE
   	   CAST(a.EventDate as date)  >>= <[Parameters].[Parameter 1]>
		AND CAST(a.EventDate as date)  << <[Parameters].[Parameter 2]>
   		AND c.PartnerID NOT IN('999','3','9263', '99')
   		AND c.OrderState NOT IN (10,50,82)
   		AND c.JobType in ('DELIVERY','Pickup')  AND c.ServiceLevel != 'Will Call'
		AND c.partnerprimaryorderid NOT IN(
		SELECT onote.[PartnerPrimaryOrderID]
		FROM [tagnet].[dbo].[tagnet_AppointmentSPN_OrderNotes] onote
		WHERE onote.NoteCode = 'NO'
		)

	GROUP BY 

	CAST(a.EventDate as date),  a.ServiceProviderID, c.partnerid, pc.Precall,c.partnerprimaryorderid, pc.partnerprimaryorderid

-- ===== [6] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query1 =====
SELECT 
		ppr.[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		ppr.Orderstatus,
		ppr.PartnerprimaryorderID,
		ppr.Lastscan,
                orders.partnerid,
		ppr.Jobtype,
		ppr.ConsigneeName,
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [LV-Reporting].[tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] ppr
                


                inner join tagnet_appointmentSPN_Orders orders on orders.partnerprimaryorderid = ppr.partnerprimaryorderid
		WHERE CAST([AddedToTable] as date) >>= <[Parameters].[Parameter 1]>
		AND CAST([AddedToTable] as date) << <[Parameters].[Parameter 2]>
		AND ((ppr.Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(ppr.Orderstatus, 16) = 'Resources Needed'))
		GROUP BY ppr.[ServiceProviderID], CAST([AddedToTable] as date),
			ppr.ORDERSTATUS,
		ppr.PARTNERPRIMARYORDERID,
		LASTSCAN,
		ppr.JOBTYPE,
                orders.partnerid,
		ppr.CONSIGNEENAME

-- ===== [7] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
select top 100 percent ord.serviceproviderid,
count(ord.partnerprimaryorderid) deliveries

from tagnet_AppointmentSPN_Orders ord

where    ord.PartnerID NOT IN('999','3','9263', '99')
   		AND ord.OrderState NOT IN (10,50,82)
		--AND ord.orderstate IN(5)
   		AND ord.JobType in ('DELIVERY', 'Pickup') 
		AND ord.ServiceLevel != 'Will Call'
		    AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

	AND ord.partnerprimaryorderid NOT IN(
		SELECT onote.[PartnerPrimaryOrderID]
		FROM [tagnet].[dbo].[tagnet_AppointmentSPN_OrderNotes] onote
		WHERE onote.NoteCode = 'NO'
		)

and ord.dlactualarrive >>= <[Parameters].[Parameter 1]>
and ord.DLActualArrive << <[Parameters].[Parameter 2]>
group by ord.ServiceProviderID
order by ServiceProviderID

-- ===== [8] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query5 =====
SELECT  ton.username, spn.ServiceProviderID, NOteCode, NoteDate,ord.partnerid, ton.PartnerPrimaryOrderID, Note FROM tagnet_AppointmentSPN_OrderNotes ton 
INNER JOIN tagnet_UserSPN2ServiceProviderID spn on spn.username = ton.username
inner join tagnet_AppointmentSPN_Orders ord on ord.partnerprimaryorderid = ton.partnerprimaryorderid
WHERE NoteCode IN ('SR', 'TB', 'FF') -- FF Freight not Found, OH - Over DOT Hours
AND NoteDate >>= <[Parameters].[Parameter 1]>
AND NoteDate << <[Parameters].[Parameter 2]>

-- ===== [9] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query3 =====
SELECT
		fc.ServiceProviderID [FC],
                ord.partnerid,
		notes.partnerprimaryorderid,
		--CAST(notes.notedate as date) [ddate],
		--COUNT(notes.PartnerPrimaryOrderID) [LFcodes]
		lfcnt.cntofLF [Cnt of LF]
		from dbo.tagnet_appointmentSPN_OrderNotes notes
                join dbo.tagnet_AppointmentSPN_Orders ord on ord.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID 
		OUTER APPLY (SELECT ord.serviceproviderid  
		FROM dbo.tagnet_AppointmentSPN_Orders ord 
		where ord.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID 
		and ord.jobtype= 'Delivery'
		  AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)) FC
		outer apply(select isnull(count(note.PartnerPrimaryOrderID),0) [cntofLF], note.notecode
		from dbo.tagnet_appointmentSPN_OrderNotes note
		where note.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
		and note.NoteCode = 'LF'
		group by note.notecode) lfcnt
		--where notes.notecode = 'LF'and 
		where CAST(notes.notedate as date) >>= <[Parameters].[Parameter 1]>
		AND cast(notes.notedate as date) <<= <[Parameters].[Parameter 2]>
                and notes.notecode = 'LF'
	
		GROUP BY fc.ServiceProviderID, ord.partnerid, lfcnt.cntofLF, notes.partnerprimaryorderid
                
		--order by fc.ServiceProviderID

-- ===== [10] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query4 =====
SELECT distinct tao.PartnerPrimaryOrderID, AccessorialCode, AccessorialInternalNote, notes.notecode, ord.partnerid
, tao.EventResourceDate, tao.DriverUsername, tao.ServiceProviderID
 FROM tagnet_AppointmentSPN_OrderAccessorials occ 
inner join dbo.tagnet_appointmentSPN_Orders ord on ord.jobrecid = occ.jobrecid 
INNER JOIN tagnet_AppointmentDispatchSPN_OrderInfo tao on tao.JobRecID = occ.JobRecID
outer apply (select * from dbo.tagnet_appointmentSPN_OrderNotes notes where notes.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
and notes.NoteCode in ('NC', 'DS')) notes
WHERE (occ.AccessorialCode = 'Service Failure' or notes.NoteCode in ('NC', 'DS'))
AND occ.CreatedDate >>= <[Parameters].[Parameter 1]>
AND occ.CreatedDate << <[Parameters].[Parameter 2]>

-- ===== [11] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query6 =====
select

orders.partnerid,
orders.serviceproviderid [FCP],
orders.partnerprimaryorderid,
--poh.DateAdded,
note.fanote,
re.[NoteDate] [RE Date],
miles.Distance,
dbo.Parker_GetWeekDayDiff(re.NoteDate, note.fanote) [FA Days],
case when 0 << miles.distance and  miles.Distance <<= 50 then '0-50' else '51-150+' end [Mileage Range]

from tagnet_AppointmentSPN_Orders orders
--join tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID



outer apply (SELECT top 1 PartnerPrimaryOrderID, NoteCode, NoteDate
    FROM dbo.tagnet_AppointmentSPN_OrderNotes ORDN
    WHERE Notecode in ('RE','IS')
    AND ordn.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID) re
    


	outer apply ( select (fa.FADate) fanote

from tagnet_AppointmentSPN_FADate fa

where fa.partnerprimaryorderid = orders.PartnerPrimaryOrderID
) note


 outer apply (Select top 1
    Distance
FROM tagnet_Geo_Zipcode2Zone z2z
    INNER JOIN tagnet_Geo_Zipcode2RouteSPN z2r on z2r.Zipcode = orders.DLZipcode
        AND z2r.IsActiveForNewWork = 1
    INNER JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = z2r.ServiceProviderID
WHERE
z2z.Destination_Zipcode = orders.DLZipcode
    AND z2z.Origin_Zipcode = spn.SPPhysicalZip
    and z2z.PartnerID = 2
 ) miles

where orders.JobType IN('Delivery')
AND OrderState NOT IN (10,50,82)
and re.NoteDate >>= <[Parameters].[Parameter 1]>
and re.NoteDate <<= <[Parameters].[Parameter 2]>
and note.fanote is not null

  AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

group by 
orders.partnerid,
orders.serviceproviderid,
orders.partnerprimaryorderid,
note.fanote,
re.NoteDate,
miles.Distance

-- ===== [12] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query2 =====
SELECT
	CAST(a.EventDate as date) [ddate], 
	a.ServiceProviderID [FC], 
	COUNT(c.PartnerPrimaryOrderID) [Deliveries], 
	c.partnerprimaryorderid,
        c.partnerid,
	SUM((CASE WHEN (d.eDEMANDResponse IS NULL AND e.JobRecID IS NULL)  THEN 0  else 1 end)) as 'eDemand' ,
	SUM(CASE WHEN jobtype = 'pickup' THEN 0 ELSE DLSCANS.scanned END) [OFDscans],
	SUM(CASE WHEN jobtype = 'pickup' THEN 0 ELSE onb.onb END) [ExpectedScans],
	pc.PartnerPrimaryOrderID as [Orders With Precall],
	pc.Precall
           
	FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
   		INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b on a.[ResourceID] = b.[ResourceID] 
   		INNER Join [dbo].[tagnet_AppointmentSPN_Orders] c on b.JobRecID = c.JobRecID
   		LEFT JOIN [tagnet].[dbo].[tagnet_AppointmentSPN_eDEMANDResponses] d on b.JobRecID = d.JobRecID
   	


   		OUTER APPLY( SELECT top 1 * FROM [tagnet].[dbo].[tagnet_AppointmentSPN_eDEMANDSurveys] x WHERE x.JobRecID = b.JobRecID) e

   		OUTER APPLY (SELECT COUNT( DISTINCT ome.MovementItem) scanned
                   		FROM dbo.tagNET_appointmentSPN_Orders ord
                   		     LEFT JOIN dbo.tagnet_AppointmentSPN_OrderMovementEvents ome ON ome.JobRecID = ord.JobRecID
                   		WHERE 1=1
                              AND ord.PartnerID = c.PartnerID
							  AND ord.partnerprimaryorderid = c.partnerprimaryorderid
							  AND ord.JobType IN ('DELIVERY')
                   		      AND ome.MovementCode = 'OutForDelivery'
                   		) DLSCANS

   		OUTER APPLY (SELECT SUM(pfi.QuantityOnboarded) onb
                   		FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi 
                   		WHERE 1=1 
							AND pfi.PartnerID = c.PartnerID
							AND pfi.partnerprimaryorderid = c.partnerprimaryorderid
                   		) onb

		outer apply (select isnull(count(distinct notes.partnerprimaryorderid),0) Precall, notes.PartnerPrimaryOrderID
						from dbo.tagnet_appointmentSPN_OrderNotes notes
						where c.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
						and notes.notecode = 'PC'
						group by notes.PartnerPrimaryOrderID
						
		)PC

	WHERE
   	   CAST(a.EventDate as date)  >>= <[Parameters].[Parameter 1]>
		AND CAST(a.EventDate as date)  << <[Parameters].[Parameter 2]>
   		AND c.PartnerID NOT IN('999','3','9263', '99')
   		AND c.OrderState NOT IN (10,50,82)
   		AND c.JobType in ('DELIVERY','Pickup')  AND c.ServiceLevel != 'Will Call'
		AND c.partnerprimaryorderid NOT IN(
		SELECT onote.[PartnerPrimaryOrderID]
		FROM [tagnet].[dbo].[tagnet_AppointmentSPN_OrderNotes] onote
		WHERE onote.NoteCode = 'NO'
		)

	GROUP BY 

	CAST(a.EventDate as date),  a.ServiceProviderID, c.partnerid, pc.Precall,c.partnerprimaryorderid, pc.partnerprimaryorderid

-- ===== [13] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query1 =====
SELECT 
		ppr.[ServiceProviderID] [FC],
		CAST([AddedToTable] as date) [ddate],
		ppr.Orderstatus,
		ppr.PartnerprimaryorderID,
		ppr.Lastscan,
                orders.partnerid,
		ppr.Jobtype,
		ppr.ConsigneeName,
		AVG(CAST(Numberofdays as decimal(10,2))) [PPRDays]
		FROM [LV-Reporting].[tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] ppr
                


                inner join tagnet_appointmentSPN_Orders orders on orders.partnerprimaryorderid = ppr.partnerprimaryorderid
		WHERE CAST([AddedToTable] as date) >>= <[Parameters].[Parameter 1]>
		AND CAST([AddedToTable] as date) << <[Parameters].[Parameter 2]>
		AND ((ppr.Orderstatus IN ('Dock Search', 'Onboard Required', 'Onboard Required w BOL', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Returns Needing Onboard')
			OR LEFT(ppr.Orderstatus, 16) = 'Resources Needed'))
		GROUP BY ppr.[ServiceProviderID], CAST([AddedToTable] as date),
			ppr.ORDERSTATUS,
		ppr.PARTNERPRIMARYORDERID,
		LASTSCAN,
		ppr.JOBTYPE,
                orders.partnerid,
		ppr.CONSIGNEENAME

-- ===== [14] Data source: Sheet1+ (Multiple Connections) | Custom SQL query: Custom SQL Query =====
select top 100 percent ord.serviceproviderid,
count(ord.partnerprimaryorderid) deliveries

from tagnet_AppointmentSPN_Orders ord

where    ord.PartnerID NOT IN('999','3','9263', '99')
   		AND ord.OrderState NOT IN (10,50,82)
		--AND ord.orderstate IN(5)
   		AND ord.JobType in ('DELIVERY', 'Pickup') 
		AND ord.ServiceLevel != 'Will Call'
		    AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

	AND ord.partnerprimaryorderid NOT IN(
		SELECT onote.[PartnerPrimaryOrderID]
		FROM [tagnet].[dbo].[tagnet_AppointmentSPN_OrderNotes] onote
		WHERE onote.NoteCode = 'NO'
		)

and ord.dlactualarrive >>= <[Parameters].[Parameter 1]>
and ord.DLActualArrive << <[Parameters].[Parameter 2]>
group by ord.ServiceProviderID
order by ServiceProviderID

