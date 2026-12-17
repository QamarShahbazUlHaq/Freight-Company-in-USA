-- Custom SQL extracted from Tableau workbook: Rescheduled Deliveries By FC
-- Project: Delivery   Workbook ID: 71708716-5b26-4a3e-8dba-8551a4de19e7
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query+ (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT

c.JobControlNumber,
c.PartnerPrimaryOrderID,
a.EventDate AS EventDate,
NC.SRCOUNT as [SRCount],
CC.CCCOUNT,
ED.EDCOUNT,
NA.NACOUNT,
RI.RICount,
WI.WICount,

/*nc.SRCount,
NC.CCCount,
NC.EDCount,
NC.NACount,
NC.RICount,
NC.WICount,*/
isnull(masp.MasterPartnerName, partner.PartnerName) as [Customer],
c.partnerID,
orde.ServiceProviderID as [FC],
c.DLActualArrive as [Delivery Date],

(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = c.DLZipcode
AND GeoZ.Origin_Zipcode = c.PUZipcode
AND GeoZ.PartnerID = '2') [Zone]


FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b
  ON a.[ResourceID] = b.[ResourceID]
INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] c
  ON b.JobRecID = c.JobRecID

outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = c.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
) ) orde

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = c.PartnerID

left join dbo.tagnet_AppointmentSPN_Partners as partner
on partner.PartnerID = c.PartnerID

outer apply (select count(notes.notecode) as [SRCount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.notecode = 'SR'
and notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

) nc

outer apply (select count(notes.notecode) as [CCCount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.notecode = 'CC'
and notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

) CC

outer apply (select count(notes.notecode) as [EDCount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.notecode = 'ED'
and notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

) ED

outer apply (select count(notes.notecode) as [NACount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.notecode = 'NA'
and notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

) NA

outer apply (select count(notes.notecode) as [RICount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.notecode = 'RI'
and notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

) RI

outer apply (select count(notes.notecode) as [WICount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.notecode = 'WI'
and notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

) WI
/*outer apply (select SUM(CASE 
WHEN NOTECODE = 'SR' THEN 1 ELSE 0 END) [SRCount],
SUM(CASE 
WHEN NOTECODE = 'CC' THEN 1 ELSE 0 END) [CCCount],
SUM(CASE 
WHEN NOTECODE = 'ED' THEN 1 ELSE 0 END) [EDCount],
SUM(CASE 
WHEN NOTECODE = 'NA' THEN 1 ELSE 0 END) [NACount],
SUM(CASE 
WHEN NOTECODE = 'RI' THEN 1 ELSE 0 END) [RICount],
SUM(CASE 
WHEN NOTECODE = 'WI' THEN 1 ELSE 0 END )[WICount]
from dbo.tagnet_AppointmentSPN_OrderNotes notes
WHERE notes.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID


) NC*/



WHERE cast(a.[EventDate] as date) << cast(GETDATE() as date)
 AND c.JobType ='DELIVERY'
--AND c.partnerID = '2'
--AND A.EVENTDATE >> GETDATE()-365
AND c.OrderState NOT IN (10,50,82)
AND c.PartnerID NOT IN (3,999,99,9263)


GROUP BY 
c.JobControlNumber,
a.EventDate,
c.partnerID,
orde.ServiceProviderID,
c.PartnerPrimaryOrderID,
c.DLActualArrive,
 masp.MasterPartnerName
 ,partner.PartnerName,
 NC.SRCOUNT,
CC.CCCOUNT,
ED.EDCOUNT,
NA.NACOUNT,
RI.RICount,
WI.WICount,
c.DLZipcode,
c.PUZipcode

/*nc.SRCount,
NC.CCCount,
NC.EDCount,
NC.NACount,
NC.RICount,
NC.WICount*/

