SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT

partners.Partnername [Customer Name], 
orders.partnerprimaryorderid [PRO Number], 
headers.Reference1,
headers.Reference2,
orders.ServiceLevel [Service Level],
orders.serviceproviderID [Service Provider],
headers.shippername [Shipper],
CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
orders.dlname [Consignee],
orders.OrderStatus[Order Status],

CASE 
	WHEN MIN(vp.PUZipcode) IS NULL
	THEN MIN(lh.PUZipcode)
	ELSE MIN(vp.PUZipcode)
END [Pickup zip],

orders.PUZipcode [Service Provider Zip],
orders.DLZipcode[Deliver Zip],
ul.state [Unload State],

(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
AND GeoZ.Origin_Zipcode = orders.PUZipcode
AND GeoZ.PartnerID = '2') [Zone],

Headers.DateAdded,

MIN(vp.PUActualArrive) [Pickup],

ISNULL(MIN(onbscan.onb), MAX(VP.puActualArrive)) as [Onboard],

MIN(lh.PUactualarrive) [FirstLineHaul Depart],
MAX(lh.dlactualarrive)[LastLineHaul Arrive],

MAX(re.notedate) [RE Date],
MIN(contact1.notedate) [1st Contact],
MIN(call1.notedate)[First Contact],

(SELECT MIN(NoteDate)
FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
AND notecode = 'NR') [NR Date],

MIN(SO.notedate)[Scheduled Online],

(SELECT MIN(LogDate)
FROM tagnet_AppointmentSPN_AuditLog AL
WHERE orders.JobRecID = AL.JobRecID
and LogText like '%to Delivery Date Scheduled%'
and LogCode = 'save') [Scheduled Manually],

(SELECT MAX(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
WHERE dr.ResourceID = jr.ResourceID
AND orders.JobRecID =jr.JobRecID) [Scheduled For],

MAX(orders.DLActualArrive) [Delivered],

(SELECT CASE WHEN COUNT(notecode) <= 1 THEN 1 ELSE COUNT(notecode) END
FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
AND notecode IN('1C','2C','3C','MC', 'SI')) [Total Contacts],

--exception notes count columns
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'AC') > 0 THEN 1 ELSE 0 END [AC],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'BP') > 0 THEN 1 ELSE 0 END [BP],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CC') > 0 THEN 1 ELSE 0 END [CC],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CI') > 0 THEN 1 ELSE 0 END [CI],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CP') > 0 THEN 1 ELSE 0 END [CP],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DA') > 0 THEN 1 ELSE 0 END [DA],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DF') > 0 THEN 1 ELSE 0 END [DF],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DR') > 0 THEN 1 ELSE 0 END [DR],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DS') > 0 THEN 1 ELSE 0 END [DS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'NR') > 0 THEN 1 ELSE 0 END [NR],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'OH') > 0 THEN 1 ELSE 0 END [OH],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'OS') > 0 THEN 1 ELSE 0 END [OS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'QP') > 0 THEN 1 ELSE 0 END [QP],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'RA') > 0 THEN 1 ELSE 0 END [RA],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'SR') > 0 THEN 1 ELSE 0 END [SR],
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'SS') > 0 THEN 1 ELSE 0 END [SS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'ST') > 0 THEN 1 ELSE 0 END [ST],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'TB') > 0 THEN 1 ELSE 0 END [TB],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'TS') > 0 THEN 1 ELSE 0 END [TS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'UP') > 0 THEN 1 ELSE 0 END [UP],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WD') > 0 THEN 1 ELSE 0 END [WD],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WI') > 0 THEN 1 ELSE 0 END [WI],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WS') > 0 THEN 1 ELSE 0 END [WS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'IS') > 0 THEN 1 ELSE 0 END [IS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'NC') > 0 THEN 1 ELSE 0 END [NC],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'MB') > 0 THEN 1 ELSE 0 END [MB],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'RH') > 0 THEN 1 ELSE 0 END [RH],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CR') > 0 THEN 1 ELSE 0 END [CR],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DW') > 0 THEN 1 ELSE 0 END [DW],
/*CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'X?') > 0 THEN 1 ELSE 0 END [X?],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XA') > 0 THEN 1 ELSE 0 END [XA],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XD') > 0 THEN 1 ELSE 0 END [XD],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XO') > 0 THEN 1 ELSE 0 END [XO],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XQ') > 0 THEN 1 ELSE 0 END [XQ],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XR') > 0 THEN 1 ELSE 0 END [XR],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XS') > 0 THEN 1 ELSE 0 END [XS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XT') > 0 THEN 1 ELSE 0 END [XT],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XU') > 0 THEN 1 ELSE 0 END [XU],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'XZ') > 0 THEN 1 ELSE 0 END [XZ],
--eDemand Survey response columns*/
Q1.Answer [Q1],
Q2.Answer [Q2],
Q3.Answer [Q3],
Q4.Answer [Q4],
Q5.Answer [Q5],
Q6.Answer [Q6],
Q7.Answer [Q7],
substring(mi.note,1,(len(mi.note)-3)) as miles
	
FROM dbo.tagnet_appointmentSPN_Orders orders

INNER JOIN dbo.tagnet_appointmentSPN_partners partners
ON orders.partnerid = partners.partnerid

LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

INNER JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers
ON orders.partnerprimaryorderid = headers.partnerprimaryorderid

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, dlactualarrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype IN ('pickup')
AND OrderState NOT IN (10,50,82)) vp
ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, zipcode, State
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE addresstype = 'ul') ul
ON ul.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, PUActualArrive, DLActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype = 'linehaul') lh
ON lh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode = 'RE') re
ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode = '1C') as call1
ON call1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode IN ('1C','2C','3C','MC','1l','2l','3l')) as contact1
ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode = 'SO') as SO
ON SO.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID
FROM dbo.tagnet_appointmentSPN_Orders
WHERE OrderState = '17') reconsign
ON reconsign.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like '%Was the delivery team prompt and courteous?%') Q1
ON Orders.JobRecID = Q1.JobRecID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like '%Was your merchandise received in good condition?%') Q2
ON Orders.JobRecID = Q2.JobRecID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like '%Are you missing any portion of your order?%') Q3
ON Orders.JobRecID = Q3.JobRecID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like '%Was there any damage to the external package of your delivery?%') Q4
ON Orders.JobRecID = Q4.JobRecID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like 'Was there any damage to your residence caused by the delivery team?') Q5
ON Orders.JobRecID = Q5.JobRecID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like '%Did you recieve a call ahead prior to delivery?%') Q6
ON Orders.JobRecID = Q6.JobRecID

LEFT JOIN(SELECT jobrecid, questionnumber,Answer
FROM dbo.tagnet_AppointmentSPN_eDEMANDSurveys
WHERE Question like 'Additional comments and concerns for your order:') Q7
ON Orders.JobRecID = Q7.JobRecID

OUTER APPLY (SELECT TOP 1 pon.partnerprimaryorderid, pon.note
FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
WHERE notecode = 'Distance'
AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
) mi

WHERE 1=1
AND orders.jobtype = 'Delivery'
AND (orders.ServiceLevel = 'Return' OR orders.orderstate = 9 OR orders.ServiceLevel = 'Swapout')
AND OrderState NOT IN (10,50,82)


AND orders.dlactualarrive between  CONVERT(datetime2(3),
       DATEADD(DAY, -8, CAST(GETDATE() AS date))) and DATEADD(MILLISECOND, -1,
       DATEADD(DAY, -1, CAST(CAST(GETDATE() AS date) AS datetime2(3))))
AND orders.ServiceLevel NOT IN('Handling Fee')
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
)
AND DateAdded >= CONVERT(datetime2(3), DATEADD(DAY, -180, CAST(GETDATE() AS date))) 
AND DateAdded < DATEADD(MILLISECOND, -1, DATEADD(DAY, -1, CAST(CAST(GETDATE() AS date) AS datetime2(3))))
AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274', '553')

GROUP BY 
partners.Partnername,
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
Headers.DateAdded,
orders.JobRecID,
orders.PartnerID,

Q1.Answer,
Q2.Answer,
Q3.Answer,
Q4.Answer,
Q5.Answer,
Q6.Answer,
Q7.Answer,
mi.note

ORDER BY orders.PartnerPrimaryOrderID
