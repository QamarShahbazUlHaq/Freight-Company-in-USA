#Imports
import datetime
from datetime import date, timedelta
import sys
import pyodbc
import unicodecsv as csv
import xlsxwriter
from xlsxwriter.utility import xl_rowcol_to_cell
import pandas as pd 
import numpy as np

import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders

#*************************************************************************************************
#************************* Thsi script is executed by NQRRawDataEmail.py *************************
#*************************************************************************************************


server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'

sql = '''
   -- SqlQueriesCurrentlyRunning
 SET	TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

DROP TABLE IF EXISTS #Orders;
DROP TABLE IF EXISTS #OrdersAll;
DROP TABLE IF EXISTS #Notes;
DROP TABLE IF EXISTS #FCT_NQR_BASE;
Drop tABLE if exists #NotesAgg;
Drop table if exists #FCT_NQR_BASE;

SELECT * 
INTO #Orders
FROM	tagnet_AppointmentSPN_Orders orders WITH (NOLOCK) 
WHERE orders.dlactualarrive > DATEADD(DAY, -90, GETDATE())
	AND orders.orderstate IN(5)
	AND orders.ServiceLevel NOT IN (
		'Will Call',
		'Return',
		'Handling Fee',
		'Swap Out'
	);

CREATE NONCLUSTERED INDEX IX_Orders_Lookup ON #Orders (PartnerPrimaryOrderID);
 
SELECT * 
INTO #OrdersAll
FROM	tagnet_AppointmentSPN_Orders orders WITH (NOLOCK) 
WHERE orders.dlactualarrive > DATEADD(DAY, -90, GETDATE())
	 and PartnerPrimaryOrderID in (select PartnerPrimaryOrderID from #Orders);
	
CREATE NONCLUSTERED INDEX IX_OrdersAll_Lookup ON #OrdersAll (PartnerPrimaryOrderID);
 
SELECT	ton.* 
INTO #Notes 
FROM tagnet_AppointmentSPN_OrderNotes ton WITH (NOLOCK) 
INNER JOIN #Orders o 
	on o.PartnerID = ton.PartnerID
	AND o.PartnerPrimaryOrderID = ton.PartnerPrimaryOrderID 
where 	NoteDate>DATEADD(DAY, -90, GETDATE());
 

CREATE NONCLUSTERED INDEX IX_Notes_Lookup ON #Notes (PartnerPrimaryOrderID)
INCLUDE (NoteDate, UserName, Note);

SELECT 
    PartnerPrimaryOrderID,
    MIN(CASE WHEN NoteCode = 'NR' THEN NoteDate END) AS NR_Date,
    MIN(CASE WHEN NoteCode = '1C' THEN NoteDate END) AS _1C_Date,
    MIN(CASE WHEN NoteCode = 'SO' THEN NoteDate END) AS SO_Date,
    MIN(CASE WHEN NoteCode = 'RE' THEN NoteDate END) AS RE_Date,
    MAX(CASE WHEN NoteCode = 'AC' THEN 1 ELSE 0 END) AS AC_Flag,
    MAX(CASE WHEN NoteCode = 'BP' THEN 1 ELSE 0 END) AS BP_Flag,
    MAX(CASE WHEN NoteCode = 'CC' THEN 1 ELSE 0 END) AS CC_Flag,
    MAX(CASE WHEN NoteCode = 'CI' THEN 1 ELSE 0 END) AS CI_Flag,
    MAX(CASE WHEN NoteCode = 'CP' THEN 1 ELSE 0 END) AS CP_Flag,
    MAX(CASE WHEN NoteCode = 'DA' THEN 1 ELSE 0 END) AS DA_Flag,
    MAX(CASE WHEN NoteCode = 'DF' THEN 1 ELSE 0 END) AS DF_Flag,
    MAX(CASE WHEN NoteCode = 'DR' THEN 1 ELSE 0 END) AS DR_Flag,
    MAX(CASE WHEN NoteCode = 'DS' THEN 1 ELSE 0 END) AS DS_Flag,
    MAX(CASE WHEN NoteCode = 'ED' THEN 1 ELSE 0 END) AS ED_Flag,
    MAX(CASE WHEN NoteCode = 'OH' THEN 1 ELSE 0 END) AS OH_Flag,
    MAX(CASE WHEN NoteCode = 'OS' THEN 1 ELSE 0 END) AS OS_Flag,
    MAX(CASE WHEN NoteCode = 'QP' THEN 1 ELSE 0 END) AS QP_Flag,
    MAX(CASE WHEN NoteCode = 'RA' THEN 1 ELSE 0 END) AS RA_Flag,
    MAX(CASE WHEN NoteCode = 'SR' THEN 1 ELSE 0 END) AS SR_Flag,
    MAX(CASE WHEN NoteCode = 'NR' THEN 1 ELSE 0 END) AS NR_Flag,
    MAX(CASE WHEN NoteCode = 'NA' THEN 1 ELSE 0 END) AS NA_Flag,
    MAX(CASE WHEN NoteCode = 'ST' THEN 1 ELSE 0 END) AS ST_Flag,
    MAX(CASE WHEN NoteCode = 'TB' THEN 1 ELSE 0 END) AS TB_Flag,
    MAX(CASE WHEN NoteCode = 'TS' THEN 1 ELSE 0 END) AS TS_Flag,
    MAX(CASE WHEN NoteCode = 'UP' THEN 1 ELSE 0 END) AS UP_Flag,
    MAX(CASE WHEN NoteCode = 'WD' THEN 1 ELSE 0 END) AS WD_Flag,
    MAX(CASE WHEN NoteCode = 'WI' THEN 1 ELSE 0 END) AS WI_Flag,
    MAX(CASE WHEN NoteCode = 'WS' THEN 1 ELSE 0 END) AS WS_Flag,
    MAX(CASE WHEN NoteCode = 'IS' THEN 1 ELSE 0 END) AS IS_Flag,
    MAX(CASE WHEN NoteCode = 'NC' THEN 1 ELSE 0 END) AS NC_Flag,
    MAX(CASE WHEN NoteCode = 'MB' THEN 1 ELSE 0 END) AS MB_Flag,
    MAX(CASE WHEN NoteCode = 'RH' THEN 1 ELSE 0 END) AS RH_Flag,
    MAX(CASE WHEN NoteCode = 'RI' THEN 1 ELSE 0 END) AS RI_Flag,
    MAX(CASE WHEN NoteCode = 'CR' THEN 1 ELSE 0 END) AS CR_Flag,
    MAX(CASE WHEN NoteCode = 'LS' THEN 1 ELSE 0 END) AS LS_Flag,
    MAX(CASE WHEN NoteCode = 'DW' THEN 1 ELSE 0 END) AS DW_Flag
INTO #NotesAgg
FROM #Notes
GROUP BY PartnerPrimaryOrderID;

-- Add an index for faster join
CREATE NONCLUSTERED INDEX IX_NotesAgg_Lookup
ON #NotesAgg (PartnerPrimaryOrderID);

SELECT
		case when orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)
		  then 'BTX'
	when orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)
		  then 'BTX'
	when orders.partnerid in (1008, 1072)
		  then 'eshipping'
	when orders.partnerid in (1128,1130)
		  then 'WWE-Sair'
	when orders.partnerid in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)
		  then 'DM'
	when orders.partnerid in (1142,1140)
		  then 'Ghent'
	when orders.partnerid in (263)
		  then 'AAFES'
	when orders.partnerid in (1092)
		  then 'TRADE MANGO'
	when orders.partnerid in (40, 335, 435, 439,1058,1059,1060,1061,1062,1063)
		  then 'ABBYSON'
	when orders.partnerid in (1046,1138)
		  then 'SURYA CARPET INC' 
	when orders.partnerid in (735, 737, 739)
		  then 'TEMPUR-SEALY INTERNATIONAL' 
	when orders.partnerid in (213,208,209,212,210,211, 272, 355, 274, 553, 355)
		  then 'Crate and Barrel'
	when orders.partnerid in (341, 343, 339,304, 811)
		  then 'CORNERSTONE BRANDS' 
	else partners.Partnername 
	end as [Customer Name],
	orders.partnerprimaryorderid [PRO Number],
	headers.Reference1,
	headers.Reference2,
	orders.ServiceLevel [Service Level],
	orders.serviceproviderID [Service Provider],
	headers.shippername [Shipper],
	CASE
		WHEN Ref.Reference Is NULL THEN Headers.ShipperName
		ELSE Ref.Reference
	END [Customer],
	orders.dlname [Consignee],
	orders.OrderStatus [Order Status],
	CASE
		WHEN MIN(vp.PUZipcode) IS NULL THEN MIN(ld.Zipcode)
		ELSE MIN(vp.PUZipcode)
	END [Pickup zip],
	orders.PUZipcode [Service Provider Zip],
	orders.DLZipcode [Deliver Zip],
	ld.state [Load State],
	ul.state [Unload State],
	(
		SELECT
			Zone
		FROM
			dbo.tagnet_Geo_Zipcode2Zone  AS GeoZ WITH (NOLOCK)
		WHERE
			GeoZ.Destination_Zipcode = orders.DLZipcode
			AND GeoZ.Origin_Zipcode = orders.PUZipcode
			AND GeoZ.PartnerID = '2'
	) [Zone],
	(
		Select
			top 1 Distance
		FROM
			dbo.tagnet_Geo_Zipcode2Zone    AS GeoZ WITH (NOLOCK)
		where
			GeoZ.Destination_Zipcode = orders.DLZipcode
			AND GeoZ.Origin_Zipcode = orders.PUZipcode
	) [Last Miles Distance],
	Headers.DateAdded,
	pap.windowstart [Pickup Ready],
	MIN(vp.PUActualArrive) [Pickup],
	onbdate.onb [Onboard],
	MIN(lh.PUactualarrive) [FirstLineHaul Depart],
	MAX(lh.dlactualarrive) [LastLineHaul Arrive],
	isnull(MAX(note_agg.RE_Date), max((lh.dlactualarrive))) [RE Date],
	MIN(contact1.notedate) [1st Contact],
	MIN(note_agg._1C_Date) [First Call],
	MIN(note_agg.NR_Date) [NR Date],
	MIN(note_agg.SO_Date) [Scheduled Online],
	(
		SELECT
			MIN(LogDate)
		FROM
			tagnet_AppointmentSPN_AuditLog    AL WITH (NOLOCK)
		WHERE
			orders.JobRecID = AL.JobRecID
			and LogText like '%to Delivery Date Scheduled%'
			and LogCode = 'save'
	) [Scheduled Manually],
	FORMAT(
		ISNULL(
			ScheduledFor.OverrideWindowStart,
			ScheduledFor.StartTime
		),
		'hh:mm tt'
	) [TimeWindowStart],
	FORMAT(
		ISNULL(
			ScheduledFor.OverrideWindowEnd,
			ScheduledFor.EndTime
		),
		'hh:mm tt'
	) [TimeWindowEnd],
	fa.note [First Available FA],
	fod.note [First Available CP],
	(
		SELECT
			MAX(DR.EventDate)
		FROM
			dbo.tagnet_AppointmentDispatchSPN_DailyResources  dr WITH (NOLOCK) ,
			dbo.tagnet_AppointmentDispatchSPN_Job2Resource    jr WITH (NOLOCK) 
		WHERE
			dr.ResourceID = jr.ResourceID
			AND orders.JobRecID = jr.JobRecID
	) [Scheduled For],
	MAX(orders.DLActualArrive) [Delivered],
	(
		SELECT
			CASE
				WHEN COUNT(notecode) <= 1 THEN 1
				ELSE COUNT(notecode)
			END
		FROM
			dbo.#Notes notes
		WHERE
			orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
			AND notecode IN(
				'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
			)
	) [Total Contacts],
	min(COALESCE(note_agg.AC_Flag,0))  [AC],
	min(COALESCE(note_agg.BP_Flag,0))  [BP],
	min(COALESCE(note_agg.CC_Flag,0))  [CC],
	min(COALESCE(note_agg.CI_Flag,0))  [CI],
	min(COALESCE(note_agg.CP_Flag,0))  [CP],
	min(COALESCE(note_agg.DA_Flag,0))  [DA],
	min(COALESCE(note_agg.DF_Flag,0))  [DF],
	min(COALESCE(note_agg.DR_Flag,0))  [DR],
	min(COALESCE(note_agg.DS_Flag,0))  [DS],
	min(COALESCE(note_agg.ED_Flag,0))  [ED],
	min(COALESCE(note_agg.OH_Flag,0))  [OH],
	min(COALESCE(note_agg.OS_Flag,0))  [OS],
    min(COALESCE(note_agg.QP_Flag,0))  [QP],
	min(COALESCE(note_agg.RA_Flag,0))  [RA],
	min(COALESCE(note_agg.SR_Flag,0))  [SR],
	min(COALESCE(note_agg.NR_Flag,0))  [NR],
	min(COALESCE(note_agg.NA_Flag,0))  [NA],
	min(COALESCE(note_agg.ST_Flag,0))  [ST],
	min(COALESCE(note_agg.TB_Flag,0))  [TB],
	min(COALESCE(note_agg.TS_Flag,0))  [TS],
	min(COALESCE(note_agg.UP_Flag,0))  [UP],
	min(COALESCE(note_agg.WD_Flag,0))  [WD],
	min(COALESCE(note_agg.WI_Flag,0))  [WI],
	min(COALESCE(note_agg.WS_Flag,0))  [WS],
	min(COALESCE(note_agg.IS_Flag,0))  [IS],
	min(COALESCE(note_agg.NC_Flag,0))  [NC],
	min(COALESCE(note_agg.MB_Flag,0))  [MB],
	min(COALESCE(note_agg.RH_Flag,0))  [RH],
	min(COALESCE(note_agg.RI_Flag,0))  [RI],
	min(COALESCE(note_agg.CR_Flag,0))  [CR],
	min(COALESCE(note_agg.LS_Flag,0))  [LS],
	min(COALESCE(note_agg.DW_Flag,0))  [DW],
	ISNULL(Q1.Answer, Q1_b.Answer) [Q1],
	ISNULL(Q2.Answer, Q2_b.Answer) [Q2],
	ISNULL(Q3.Answer, Q3_b.Answer) [Q3],
	ISNULL(Q4.Answer, Q4_b.Answer) [Q4],
	ISNULL(Q5.Answer, Q5_b.Answer) [Q5],
	ISNULL(Q6.Answer, Q6_b.Answer) [Q6],
	ISNULL(Q7.Answer, Q7_b.Answer) [Q7],
	substring(mi.note, 1,(len(mi.note) -3)) as miles,
	LTRIM(RTRIM(CAST(orders.partnerid AS VARCHAR(100)))) + '-' + partners.Partnername [Child Customer Name],
	orders.partnerid,
	cast(NULL as date) as offered
	into #FCT_NQR_BASE
FROM
	#Orders orders
	left join #NotesAgg note_agg 
		on orders.PartnerPrimaryOrderID=note_agg.PartnerPrimaryOrderID
	OUTER APPLY (
		SELECT
			TOP 1 *
		FROM
			#Orders idp WHERE idp.PartnerID = orders.PartnerID
			AND idp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			AND idp.JobRecID <> orders.JobRecID
			AND idp.JobType = orders.JobType
	) idp
	outer apply (
		select
			top 1 substring(ordn.note, 23, 11) note
		from
			dbo.#Notes ordn
		where
			ordn.partnerid = orders.PartnerID
			and ordn.partnerprimaryorderId = orders.partnerprimaryorderID
			and username in ('TAGNET')
			and ordn.notecode = 'FA' --and 
		ORDER BY
			ordn.notedate
	) fa
	outer apply (
		select
			top 1 substring(n.note, 72, 11) note
		from
			#Notes n
		where
			ORDERS.PartnerID = N.PartnerID
			AND orders.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
			AND notecode = 'CP'
			and username IN ('SCHEDULING', 'RDY2SCH')
			and exists (
				select
					notecode
				from
					#Notes note
				where
					note.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
					and notecode = 'SO'
			)
	) fod
	INNER JOIN dbo.tagnet_appointmentSPN_partners    partners WITH (NOLOCK) 
		ON orders.partnerid = partners.partnerid
	LEFT JOIN (
		SELECT
			PartnerPrimaryOrderID,
			ReferenceType,
			Reference
		FROM
			dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences WITH (NOLOCK)
		WHERE
			ReferenceType = 'TG'
	) as Ref ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID
	INNER JOIN dbo.tagnet_appointmentSPN_partnerorderheaders     headers WITH (NOLOCK)
        ON orders.partnerprimaryorderid = headers.partnerprimaryorderid
	LEFT JOIN(
		SELECT
			PartnerPrimaryOrderID,
			puzipcode,
			dlactualarrive,
			PUActualArrive
		FROM
			 #OrdersAll  WITH (NOLOCK)
		WHERE
			jobtype = 'vendor_pickup'
			AND OrderState NOT IN (10, 50, 82)
	) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	outer apply(
		SELECT
			min(puzipcode) puzipcode
		FROM
			#OrdersAll  vp WITH (NOLOCK)
		WHERE
			jobtype = 'vendor_pickup'
			AND OrderState NOT IN (10, 50, 82)
			and vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	) vp2
	LEFT JOIN (
		SELECT
			PartnerPrimaryOrderID,
			zipcode,
			State
		FROM
			dbo.tagnet_AppointmentSPN_PartnerAddressPoints  WITH (NOLOCK)
		WHERE
			addresstype = 'ul'
	) ul ON ul.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
	LEFT JOIN(
		SELECT
			PartnerPrimaryOrderID,
			puzipcode,
			PUActualArrive,
			DLActualArrive
		FROM
			#OrdersAll  WITH (NOLOCK)
		WHERE
			jobtype = 'linehaul'
	) lh ON lh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT
			PartnerPrimaryOrderID,
			NoteCode,
			NoteDate
		FROM
			dbo.#Notes
		WHERE
			Notecode IN (
				'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
			)
	) as contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT
			PartnerPrimaryOrderID
		FROM
			#OrdersAll  WITH (NOLOCK)
		WHERE
			OrderState = '17'
	) reconsign ON reconsign.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like '%Was the delivery team prompt and courteous?%'
	) Q1 ON Orders.JobRecID = Q1.JobRecID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like '%Was your merchandise received in good condition?%'
	) Q2 ON Orders.JobRecID = Q2.JobRecID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like '%Are you missing any portion of your order?%'
	) Q3 ON Orders.JobRecID = Q3.JobRecID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like '%Was there any damage to the external package of your delivery?%'
	) Q4 ON Orders.JobRecID = Q4.JobRecID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like 'Was there any damage to your residence caused by the delivery team?'
	) Q5 ON Orders.JobRecID = Q5.JobRecID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like '%Did you recieve a call ahead prior to delivery?%'
	) Q6 ON Orders.JobRecID = Q6.JobRecID
	LEFT JOIN(
		SELECT
			jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			Question like 'Additional comments and concerns for your order:'
	) Q7 ON Orders.JobRecID = Q7.JobRecID
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like '%Was the delivery team prompt and courteous?%'
	) Q1_b
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like '%Was your merchandise received in good condition?%'
	) Q2_b
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like '%Are you missing any portion of your order?%'
	) Q3_b
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like '%Was there any damage to the external package of your delivery?%'
	) Q4_b
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like 'Was there any damage to your residence caused by the delivery team?'
	) Q5_b
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like '%Did you recieve a call ahead prior to delivery?%'
	) Q6_b
	OUTER APPLY(
		SELECT
			top 1 jobrecid,
			questionnumber,
			Answer
		FROM
			dbo.tagnet_AppointmentSPN_eDEMANDSurveys  WITH (NOLOCK)
		WHERE
			idp.JobRecID = JobRecID
			AND Question like 'Additional comments and concerns for your order:'
	) Q7_b
	OUTER APPLY (
		SELECT
			TOP 1 pon.partnerprimaryorderid,
			pon.note
		FROM
			tagnet_AppointmentSPN_PartnerOrderNotes    pon WITH (NOLOCK)
		WHERE
			ORDERS.PartnerID = PON.PartnerID -- This fisrt where is not included in Cornerstone, should not matter though 
			AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
			AND notecode = 'Distance'
	) mi
	LEFT JOIN (
		SELECT
			origin.partnerprimaryorderid,
			origin.AddressType,
			origin.Name,
			origin.City,
			origin.State,
			origin.Zipcode,
			spn.ServiceProviderID
		FROM
			dbo.tagnet_AppointmentSPN_PartnerAddressPoints    origin WITH (NOLOCK)
		LEFT JOIN tagnet_AppointmentSPN_ServiceProviders    spn  WITH (NOLOCK)
            on spn.ServiceProviderID = LEFT(origin.Name, 5)
		WHERE
			Addresstype = 'LD'
	) as LD ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
	OUTER APPLY (
		SELECT
			TOP 1 DR.EventDate,
			jr.OverrideWindowStart,
			jr.OverrideWindowEnd,
			ew.StartTime,
			ew.EndTime
		FROM
			dbo.tagnet_AppointmentDispatchSPN_DailyResources    dr WITH (NOLOCK),
			tagnet_AppointmentDispatchSPN_EventWindows    ew WITH (NOLOCK),
			dbo.tagnet_AppointmentDispatchSPN_Job2Resource    jr WITH (NOLOCK)
			JOIN dbo.#Orders Orders2 on Orders2.JobRecID = jr.JobRecID
		WHERE
			1 = 1
			AND ORDERS2.PARTNERid = ORDERS.PARTNERID -- THIS one is not on the Cornerstone one
			AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			AND dr.ResourceID = jr.ResourceID
			AND orders2.JobRecID = jr.JobRecID
			AND ew.EventWindowID = dr.EventWindowID
			AND orders2.jobtype = 'Delivery'
		ORDER BY
			DR.EventDate DESC
	) ScheduledFor
	OUTER APPLY(
		SELECT
			MIN(ome.movementdate) onb
		FROM
			dbo.tagnet_AppointmentSPN_OrderMovementEvents    ome WITH (NOLOCK)
		JOIN #OrdersAll    ord  WITH (NOLOCK)
            ON ome.JobRecID = ord.JobRecID
		WHERE
			ORD.PARTNERID = ORDERS.PARTNERID
			AND ord.partnerprimaryorderid = Orders.partnerprimaryorderid
			AND MovementFacilityId NOT IN(
				'ASN','NC012','IL012','WA029','DDDC','WDDC','WCDC','ACKTX','CA043','CO007','LVSAC','NC011','NJ008','SCDCH','SCDCO','SCDDP','SCDDV','SCDPT'
			)
			AND MovementCode IN ('SetOnboardScan', 'SetTruckLoad', 'SetTruckUnload')
		GROUP BY
			partnerprimaryorderid
	) Onbdate
	outer apply (
		select
			windowstart
		from
			tagnet_AppointmentSPN_PartnerAddressPoints    pap WITH (NOLOCK)
		WHERE
			pap.partnerprimaryorderid = orders.partnerprimaryorderid
			and pap.AddressType = 'LD'
	) pap
WHERE orders.ServiceProviderID NOT IN (
		SELECT
			ServiceProviderID
		FROM
			tagnet_AppointmentSPN_ServiceProviders
		WHERE
			ISNULL(MasterSPCode, '') <> ''
	)
GROUP BY
	case when orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)
		  then 'BTX'
	when orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)
		  then 'BTX'
	when orders.partnerid in (1008, 1072)
		  then 'eshipping'
	when orders.partnerid in (1128,1130)
		  then 'WWE-Sair'
	when orders.partnerid in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)
		  then 'DM'
	when orders.partnerid in (1142,1140)
		  then 'Ghent'
	when orders.partnerid in (263)
		  then 'AAFES'
	when orders.partnerid in (1092)
		  then 'TRADE MANGO'
	when orders.partnerid in (40, 335, 435, 439,1058,1059,1060,1061,1062,1063)
		  then 'ABBYSON'
	when orders.partnerid in (1046,1138)
		  then 'SURYA CARPET INC' 
	when orders.partnerid in (735, 737, 739)
		  then 'TEMPUR-SEALY INTERNATIONAL' 
	when orders.partnerid in (213,208,209,212,210,211, 272, 355, 274, 553, 355)
		  then 'Crate and Barrel'
	when orders.partnerid in (341, 343, 339,304, 811)
		  then 'CORNERSTONE BRANDS' 
	else partners.Partnername 
	end ,
	headers.Reference1,
	headers.Reference2,
	orders.partnerprimaryorderid,
	orders.ServiceLevel,
	orders.serviceproviderID,
	headers.shippername,
	Ref.Reference,
	orders.dlname,
	orders.OrderStatus,
	vp.PUZipcode,
	orders.PUZipcode,
	orders.DLZipcode,
	ul.state,
	ld.state,
	Headers.DateAdded,
	scheduledfor.OverrideWindowStart,
	scheduledfor.OverrideWindowEnd,
	scheduledfor.StartTime,
	scheduledfor.EndTime,
	orders.JobRecID,
	mi.note,
	pap.windowstart,
	orders.PartnerID,
	onbdate.onb,
	fa.note,
	fod.note,
	Q1.Answer,
	Q2.Answer,
	Q3.Answer,
	Q4.Answer,
	Q5.Answer,
	Q6.Answer,
	Q7.Answer,
	Q1_b.Answer,
	Q2_b.Answer,
	Q3_b.Answer,
	Q4_b.Answer,
	Q5_b.Answer,
	Q6_b.Answer,
	Q7_b.Answer,
	LTRIM(RTRIM(CAST(orders.partnerid AS VARCHAR(100)))) + '-' + partners.Partnername,
	orders.partnerid ;
	
 
	
	
	
	
	
	
	
	
	
	
	
--***************************************************************	
IF OBJECT_ID('tempdb..#FCT_NQR_BASE2') IS NOT NULL 
        DROP TABLE #FCT_NQR_BASE2;

SELECT 
  f.*,
  CoalescE(CASE 
    WHEN F.[RE Date] IS NULL OR CAST(F.[RE Date] AS VARCHAR) IN ('NULL', '') THEN (
      SELECT SUM(C.isweekday)
      FROM enum.Calendar C
      WHERE C.date > CAST(F.[Pickup Ready] AS DATE)
        AND C.date <= CAST(F.[RE Date] AS DATE)
    )
    ELSE (
      SELECT SUM(C.isweekday)
      FROM enum.Calendar C
      WHERE C.date > CAST(F.[Pickup Ready] AS DATE)
        AND C.date <= CAST(F.[Onboard] AS DATE)
    )
  END,0) AS Pickup2,
 Coalesce(
  CASE 
    WHEN (
      F.[Customer] = 'LEISURE TIME PRODUCTS'
      AND C1.[weekdaynumber] IN (1, 7) -- Pickup is weekend
    ) THEN 
      CASE 
        WHEN (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        ) < 0 THEN 0
        ELSE (
          SELECT SUM(C.isweekday) - 1
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        )
      END
    WHEN (
      F.[Customer] = 'LEISURE TIME PRODUCTS'
    ) THEN 
      CASE 
        WHEN (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        ) < 0 THEN 0
        ELSE (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Pickup] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        )
      END

    ELSE 
      CASE 
        WHEN (
          SELECT SUM(C.isweekday)
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Onboard] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        ) < 0 THEN 0
        ELSE (
          SELECT SUM(C.isweekday) - 
            CASE WHEN C2.[weekdaynumber] IN (1,7) THEN 1 ELSE 0 END
          FROM enum.Calendar C
          WHERE C.date > CAST(F.[Onboard] AS DATE)
            AND C.date <= CAST(F.[RE Date] AS DATE)
        )
      END
  END,0) AS [LineHaul Transit],
  (
    SELECT SUM(C.isweekday)
    FROM enum.Calendar C
    WHERE C.date > CAST(F.[RE Date] AS DATE)
      AND C.date <= CAST(F.[Delivered] AS DATE)
  ) AS [FCP Transit]
into #FCT_NQR_BASE2
FROM #FCT_NQR_BASE F
LEFT JOIN enum.Calendar C1 ON CAST(F.[Pickup] AS DATE) = C1.date
LEFT JOIN enum.Calendar C2 ON CAST(F.[Onboard] AS DATE) = C2.date;


IF OBJECT_ID('tempdb..#FCT_NQR_BASE3') IS NOT NULL 
        DROP TABLE #FCT_NQR_BASE3;
		
select f.*,CASE
        /* Excel: IF(BZ<=0, CA, …) */
        WHEN F.[LineHaul Transit] <= 0
            THEN F.[FCP Transit]

        ELSE
        COALESCE(
        CASE
            /* ===== Primary calc using RE Date ===== */
            WHEN
            (
                SELECT
                    COUNT(*) 
                    - CASE WHEN CStart.weekdaynumber IN (1,7) THEN 1 ELSE 0 END
                FROM enum.Calendar C
                WHERE C.date > CAST(S.StartDate AS DATE)
                  AND C.date <= CAST(F.[RE Date] AS DATE)
                  AND C.isweekday = 1
            ) < 0

            /* ===== If negative → Delivered +1 ===== */
            THEN
            (
                SELECT
                    COUNT(*)
                    - CASE WHEN CStart.weekdaynumber IN (1,7) THEN 1 ELSE 0 END
                FROM enum.Calendar C
                WHERE C.date > CAST(S.StartDate AS DATE)
                  AND C.date <= CAST(F.[Delivered] AS DATE)
                  AND C.isweekday = 1
            ) + 1

            /* ===== Else → Delivered (normal path) ===== */
            ELSE
            (
                SELECT
                    COUNT(*)
                    - CASE WHEN CStart.weekdaynumber IN (1,7) THEN 1 ELSE 0 END
                FROM enum.Calendar C
                WHERE C.date > CAST(S.StartDate AS DATE)
                  AND C.date <= CAST(F.[Delivered] AS DATE)
                  AND C.isweekday = 1
            )
        END,
        F.[LineHaul Transit]   -- Excel IFERROR fallback
        )
    END AS   [Total Tansit]
	,coalesce(
 (
    SELECT SUM(C.isweekday)
    FROM enum.Calendar C
    WHERE C.DATE > CAST(F.[RE Date] AS DATE)
      AND C.DATE <= CAST(F.[First Available FA] AS DATE)
      AND C.isweekday = 1
  ),0) AS [RE-FA],
  CASE 
    WHEN F.[LineHaul Transit] <= 0 THEN F.[FCP Transit]
    
    ELSE
      CASE 
        -- Determine the starting point based on Service Provider
        WHEN F.[Service Provider] = 'LEISURE TIME PRODUCTS' THEN
          CASE 
            WHEN C1.weekdaynumber IN (1,7) THEN
              -- If [Pickup] is weekend, subtract 1 from calendar days between Pickup and RE Date
              CASE 
                WHEN (
                  SELECT COUNT(*)
                  FROM enum.Calendar C
                  WHERE C.date > CAST(F.[Pickup] AS DATE)
                    AND C.date <= CAST(F.[RE Date] AS DATE)
                    AND c.isweekday = 1
                ) < 0 THEN
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Pickup] AS DATE)
                      AND C.date <= CAST(F.[Delivered] AS DATE)
                      AND c.isweekday = 1
                  ) + 1
                ELSE
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Pickup] AS DATE)
                      AND C.date <= CAST(F.[First Available FA] AS DATE)
                      AND c.isweekday = 1
                  ) - 1
              END
            ELSE
              (
                SELECT COUNT(*)
                FROM enum.Calendar C
                WHERE C.date > CAST(F.[Pickup] AS DATE)
                  AND C.date <= CAST(F.[First Available FA] AS DATE)
                  AND c.isweekday = 1
              )
          END

        ELSE
          CASE 
            WHEN C2.weekdaynumber IN (1,7) THEN
              CASE 
                WHEN (
                  SELECT COUNT(*)
                  FROM enum.Calendar C
                  WHERE C.date > CAST(F.[Onboard] AS DATE)
                    AND C.date <= CAST(F.[RE Date] AS DATE)
                    AND c.isweekday = 1
                ) < 0 THEN
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Onboard] AS DATE)
                      AND C.date <= CAST(F.[Delivered] AS DATE)
                      AND c.isweekday = 1
                  ) + 1
                ELSE
                  (
                    SELECT COUNT(*)
                    FROM enum.Calendar C
                    WHERE C.date > CAST(F.[Onboard] AS DATE)
                      AND C.date <= CAST(F.[First Available FA] AS DATE)
                      AND c.isweekday = 1
                  ) - 1
              END
            ELSE
              (
                SELECT COUNT(*)
                FROM enum.Calendar C
                WHERE C.date > CAST(F.[Onboard] AS DATE)
                  AND C.date <= CAST(F.[First Available FA] AS DATE)
                  AND c.isweekday = 1
              )
          END
      END
  END AS [FA Total Transit]
    ,
  coalescE((
  SELECT SUM(C.isWeekday)
FROM enum.Calendar C
WHERE C.date > CAST(F.[RE Date] AS DATE)
  AND C.date <= CAST(F.[First Call] AS DATE)
),0) [First Contact Days]
,
 (
    ISNULL(F.[AC], 0) +
    ISNULL(F.[BP], 0) +
    ISNULL(F.[CC], 0) +
    ISNULL(F.[CI], 0) +
    ISNULL(F.[CP], 0) +
    ISNULL(F.[DA], 0) +
    ISNULL(F.[DF], 0) +
    ISNULL(F.[DR], 0) +
    ISNULL(F.[DS], 0) +
    ISNULL(F.[ED], 0) +
    ISNULL(F.[OH], 0) +
    ISNULL(F.[OS], 0) +
    ISNULL(F.[QP], 0) +
    ISNULL(F.[RA], 0) +
    ISNULL(F.[SR], 0) +
    ISNULL(F.[NR], 0) +       -- Column AZ
    ISNULL(F.[NA], 0) +
    ISNULL(F.[ST], 0) +
    ISNULL(F.[TB], 0) +
    ISNULL(F.[TS], 0) +
    ISNULL(F.[UP], 0) +
    ISNULL(F.[WD], 0) +
    ISNULL(F.[WI], 0) +
    ISNULL(F.[WS], 0)
  ) AS [Exceptions Count],
  
 (
    ISNULL(F.[AC], 0) +
    ISNULL(F.[BP], 0) +
    ISNULL(F.[CC], 0) +
    ISNULL(F.[CI], 0) +
    ISNULL(F.[CP], 0) +
    ISNULL(F.[OH], 0) +
    ISNULL(F.[QP], 0) +
    ISNULL(F.[RA], 0) +
    ISNULL(F.[ST], 0) +
    ISNULL(F.[TS], 0) +
    ISNULL(F.[UP], 0) +
    ISNULL(F.[WD], 0) +
    ISNULL(F.[WI], 0) +
    ISNULL(F.[DW], 0)
  ) AS     [Uncontrollable],
   (
    ISNULL(F.[DA], 0) +  -- AP
    ISNULL(F.[DF], 0) +  -- AQ
    ISNULL(F.[DR], 0) +  -- AR
    ISNULL(F.[OS], 0) +  -- AV
    ISNULL(F.[NR], 0) +  -- AY
    ISNULL(F.[TB], 0) +  -- BC
    ISNULL(F.[WS], 0)    -- BH
  ) as [Controllable],
 CASE 
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 75.0 OR TRY_CAST ( F.[Miles] as numeric) IS NULL THEN 'Local'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 300.0 THEN '75-300'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 600.0 THEN '301-600'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 900.0 THEN '601-900'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 1200.0 THEN '901-1200'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 1500.0 THEN '1201-1500'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 1800.0 THEN '1501-1800'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 2100.0 THEN '1801-2100'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 2400.0 THEN '2101-2400'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 2700.0 THEN '2401-2700'
    WHEN TRY_CAST ( F.[Miles] as numeric) <= 3000.0 THEN '2701-3000'
    WHEN TRY_CAST ( F.[Miles] as numeric) > 3000.0 THEN 'Over 3000'
  END AS [Range],
  CASE 
    WHEN 
      (F.[Q1] IN ('NULL', '#N/A') OR F.[Q1] IS NULL) AND
      (F.[Q2] IN ('NULL', '#N/A') OR F.[Q2] IS NULL) AND
      (F.[Q3] IN ('NULL', '#N/A') OR F.[Q3] IS NULL) AND
      (F.[Q4] IN ('NULL', '#N/A') OR F.[Q4] IS NULL) AND
      (F.[Q5] IN ('NULL', '#N/A') OR F.[Q5] IS NULL)
    THEN  'FALSE'
    ELSE 'TRUE'
  END AS [Survey],
  [Customer Name] as [CUSTOMER CLASS],
 
  CASE 
    WHEN TRY_CAST(F.[Scheduled For] AS FLOAT) IS NOT NULL 
      AND TRY_CAST(F.[Delivered] AS FLOAT) IS NOT NULL THEN
        CASE 
          WHEN FLOOR(CAST(F.[Scheduled For] AS FLOAT)) = FLOOR(CAST(F.[Delivered] AS FLOAT)) THEN 'TRUE'
          ELSE 'FALSE'
        END
    ELSE 'TRUE'  -- Matches Excel's IFERROR fallback to TRUE
  END AS [t/f],
  CASE
    WHEN CONVERT(DATE, F.[Delivered]) = CONVERT(DATE, F.[Scheduled For]) THEN
      CASE
        WHEN CAST(F.[Delivered] AS TIME) < TRY_CAST(F.[TimeWindowStart] AS TIME) THEN 'Early'
        WHEN CAST(F.[Delivered] AS TIME) > TRY_CAST(F.[TimeWindowEnd] AS TIME) THEN 'Late'
        ELSE 'OnTime'
      END
    ELSE 'Wrong Day'
  END AS [Time Window]
into #FCT_NQR_BASE3
from #FCT_NQR_BASE2 f
LEFT JOIN enum.Calendar C1 ON CAST(F.[Pickup] AS DATE) = C1.date
LEFT JOIN enum.Calendar C2 ON CAST(F.[Onboard] AS DATE) = C2.date
CROSS APPLY (
    SELECT
        CASE
            WHEN F.[Service Provider] = 'LEISURE TIME PRODUCTS'
                THEN F.[Pickup]
            ELSE F.[Onboard]
        END AS StartDate
) S
/* Excel: WEEKDAY(StartDate) */
LEFT JOIN enum.Calendar CStart
    ON CAST(S.StartDate AS DATE) = CStart.date;


Drop tABLE if exists #FCT_NQR_BASE4;

SELECT 
  F.*,
  CASE 
    WHEN F.[CUSTOMER CLASS] = 'Tempur-Sealy' THEN
      CASE 
        WHEN TRY_CAST(F.[Miles] AS FLOAT) <= 75 THEN 'Zone-1'
        WHEN TRY_CAST(F.[Miles] AS FLOAT) <= 150 THEN 'Zone-2'
        WHEN TRY_CAST(F.[Miles] AS FLOAT) >= 151 THEN 'Zone-3'
        ELSE 'Unknown'
      END
    ELSE 'Not Tempur-Sealy'
  END AS [TempurZone]
into #FCT_NQR_BASE4
FROM #FCT_NQR_BASE3 F
ORDER BY F.[pro number];

CREATE NONCLUSTERED INDEX IX_FCT_NQR_BASE4_Lookup ON #FCT_NQR_BASE4 ([PRO Number]);

delete from dbo.FCT_DELIVERIES_AND_APPROVED
where [PRO Number] in (select [PRO Number] from #FCT_NQR_BASE4);

-- drop table dbo.FCT_DELIVERIES_AND_APPROVED
insert into dbo.FCT_DELIVERIES_AND_APPROVED
select a.*,cast(0 as bit) as Updated_Flag
from #FCT_NQR_BASE4 a;

--EXEC sp_rename 'dbo.FCT_DELIVERIES_AND_APPROVED', 'dbo.FCT_DELIVERIES_AND_APPROVED_BKP20270715';

delete from dbo.FCT_NQR_ORDERS;

insert into dbo.FCT_NQR_ORDERS
Select
--Partners.PartnerName,
case when orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)
		  then 'BTX'
	when orders.partnerid in (1008, 1072)
		  then 'eshipping'
	when orders.partnerid in (1128,1130)
		  then 'WWE-Sair'
	when orders.partnerid in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)
		  then 'DM'
	when orders.partnerid in (1142,1140)
		  then 'Ghent'
	when orders.partnerid in (263)
		  then 'AAFES'
	when orders.partnerid in (1092)
		  then 'TRADE MANGO'
	when orders.partnerid in (40, 335, 435, 439,1058,1059,1060,1061,1062,1063)
		  then 'ABBYSON'
	when orders.partnerid in (1046,1138)
		  then 'SURYA CARPET INC' 
	when orders.partnerid in (735, 737, 739)
		  then 'TEMPUR-SEALY INTERNATIONAL' 
	when orders.partnerid in (213,208,209,212,210,211, 272, 355, 274, 553, 355)
		  then 'Crate and Barrel'
	when orders.partnerid in (341, 343, 339,304, 811)
		  then 'CORNERSTONE BRANDS' 
	else partners.Partnername 
	end as [Partner Name],
Headers.ShipperName,
CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
Orders.PartnerPrimaryOrderID,
ld.Zipcode [Ld Zipcode],
ul.zipcode ulzipcode,
UL.state,
Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],
MAX(ConfirmedDL.lastdl) as [Delivered],
CASE WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Return],
CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?],
partners.Partnername as [Child Customer Name] ,
0
FROM dbo.tagnet_appointmentSPN_Orders as Orders
INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID
LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'vendor_pickup'
AND OrderStatus !='Canceled/Ignore') as VP
ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID
LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, DLZipcode, OrderStatus
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore') as DLstate
ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID, origin.Address1
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= '2025-01-01 00:00:00.000'
GROUP BY
case when orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120)
		  then 'BTX'
	when orders.partnerid in (1008, 1072)
		  then 'eshipping'
	when orders.partnerid in (1128,1130)
		  then 'WWE-Sair'
	when orders.partnerid in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)
		  then 'DM'
	when orders.partnerid in (1142,1140)
		  then 'Ghent'
	when orders.partnerid in (263)
		  then 'AAFES'
	when orders.partnerid in (1092)
		  then 'TRADE MANGO'
	when orders.partnerid in (40, 335, 435, 439,1058,1059,1060,1061,1062,1063)
		  then 'ABBYSON'
	when orders.partnerid in (1046,1138)
		  then 'SURYA CARPET INC' 
	when orders.partnerid in (735, 737, 739)
		  then 'TEMPUR-SEALY INTERNATIONAL' 
	when orders.partnerid in (213,208,209,212,210,211, 272, 355, 274, 553, 355)
		  then 'Crate and Barrel'
	when orders.partnerid in (341, 343, 339,304, 811)
		  then 'CORNERSTONE BRANDS' 
	else partners.Partnername 
	end,
Headers.ShipperName,
ld.Zipcode,
ul.zipcode,
UL.state,
Ref.Reference,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
onbscan.onb,
ConfirmedDL.lastdl,
partners.Partnername  ;
    '''
def send_email(body):
    smtp_server = 'smtp.gmail.com'
    smtp_port = 587
    smtp_username = 'masked_user'
    smtp_password = "********"
    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    message = MIMEMultipart()
    message['From'] = 'user_408400@example.com'
    message['To'] = 'user_408400@example.com'
    message['Subject'] = rf"NQRTransformData Python Script failed at {date_str}"
    message.attach(MIMEText(body, 'html'))
    with smtplib.SMTP(smtp_server, smtp_port) as smtp:
        smtp.starttls()
        smtp.login(smtp_username, smtp_password)
        smtp.send_message(message)

    print(f"Email sent successfully with attachment")
 
 

def RunSqlCode( ):
    print("    Running SQL code to Refresh Tables in SQL Server ...")
    
    try:
        cnxn = pyodbc.connect(
            'DRIVER={ODBC Driver 17 for SQL Server};'
            f'SERVER={server};DATABASE={database};UID={username};PWD={password}',
            timeout=0,
            autocommit=True
        )
        cursor = cnxn.cursor()
        
        # Fixed the indentation of this inner block
        try:
            cursor.execute(sql)
        except Exception as e:
            send_email(str(e))
            raise
            
        print("Execution done")
        cursor.close()
        cnxn.close()  # Good practice to close the connection as well!
        
    except Exception as e:
        print(f"Error: {e}")

def main():
    RunSqlCode()


main()