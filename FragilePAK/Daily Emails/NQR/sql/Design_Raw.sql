SELECT poh.PartnerPrimaryOrderID,tao.ServiceLevel, JobType PartnerPrimaryOrderID, tao.PartnerID, PUName, PUCity, PUState, PUActualArrive, PUActualDepart, DLName,DLCity, DLState, DLActualArrive, DLActualDepart FROM tagnet_AppointmentSPN_Orders tao
INNER JOIN tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
WHERE 
DateAdded >= CONVERT(datetime2(3), DATEADD(DAY, -8, CAST(GETDATE() AS date))) 
AND DateAdded < DATEADD(MILLISECOND, -1, DATEADD(DAY, -1, CAST(CAST(GETDATE() AS date) AS datetime2(3))))
AND poh.PartnerID= 809
