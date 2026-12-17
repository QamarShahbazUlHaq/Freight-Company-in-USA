-- SQL_OPTIMIZED version of sql/Eshipping_Orders.sql: same query, but it first copies only this report's orders
-- (and their headers, addresses, references and scan events) into small indexed temp tables,
-- instead of scanning the whole database. Output verified identical to the original.
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

-- ===== OPTIMIZED: copy only the rows this report needs into indexed temp tables =====
-- (main query below is unchanged, it just reads these small tables instead of the full ones)
SET NOCOUNT ON;
DROP TABLE IF EXISTS #opt_Orders_Eshipping_Orders;
DROP TABLE IF EXISTS #opt_Headers_Eshipping_Orders;
DROP TABLE IF EXISTS #opt_AddressPoints_Eshipping_Orders;
DROP TABLE IF EXISTS #opt_AddRefs_Eshipping_Orders;
DROP TABLE IF EXISTS #opt_MoveEvents_Eshipping_Orders;
DROP TABLE IF EXISTS #opt_Keys_Eshipping_Orders;
SELECT DISTINCT Orders.PartnerPrimaryOrderID INTO #opt_Keys_Eshipping_Orders
FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= DATEADD(DAY, -365, GETDATE())
and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')

 

-- No Final Mile

/* and orders.PartnerID not in (91017,91016,91009,91008,91007,91006,9938,9937,9930,9929,
							 9923,9922,9919,9918,9917,9916,9898,9897,9886,9885,9880,
							 9879,9860,9859,9756,9754,9753,9750,9749,9678,9668,9667,
							 9664,9663,9304,9303,1017,1016,1009,1008,1007,1006,938,
							 937,930,929,923,922,919,918,917,916,898,897,886,885,
							 880,879,860,859,853,754,753,750,749,687,668,667,664,
							 663,353,303,733,734,735,736,737,738,739,740)*/

--BTX
--and orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120,1226)

--Crate
--and orders.partnerid in ('213','208','209','212','210','211', '272', '355', '274', '553', '355')


--Aafes
--and orders.partnerid in ('263')

--Abbyson 
--and orders.PartnerID in ('40', '335', '435', '439','1058','1059','1060','1061','1062','1063')

--Tempur Sealy
--and Orders.PartnerID IN('735', '737', '739')

--CornerStone
--AND orders.PartnerID in ('341', '343', '339','304', '811', '1252','1254')


-- Eshipping
and orders.PartnerID in (1008, 1072)

--WWE-Sair
--and orders.PartnerID in (1128,1130)

--Ghent
--and orders.PartnerID in (1140,1142)

-- DM
--and orders.PartnerID  in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)

-- Life Fitness
--and orders.PartnerID  in ( select partnerid from tagnet_AppointmentSPN_Partners where PartnerName like 'BTX-Life%')

-- Lovesac
--and orders.PartnerID  in  ( select partnerid from tagnet_AppointmentSPN_Partners where PartnerName like 'Lovesac%')

--and orders.partnerID in (1032)
--AND orders.PartnerID NOT IN('999','3','9263', '99')
--and orders.PartnerID in ('341', '343', '339','304', '811', '1252','1254')
--AND Orders.PartnerID in ('40', '335', '435', '439','1058','1059','1060','1061','1062','1063')
--AND Orders.PartnerID IN('809')
--AND Orders.PartnerID in ('813')
--AND Orders.PartnerID IN('721', '723')
--AND partners.Partnername in ('%Dania%', '%Scandinavian Designs%')
--AND headers.shippername in ('Rove', 'Four Hands', 'Houston Houston')
--and ld.Address1 like '%5600 Knot%'
--AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274', '553', '335')
--and orders.PartnerID in ('375', '377', '379', '381')
--and confirmedDL.lastdl is null
--and orders.PartnerID IN('735', '737', '739')
--and orders.PartnerID in ('607', '609')

--and orders.ServiceProviderID like '%NC014%'
--AND orders.PartnerID IN ('263')
--and notes.NoteCode = 'HO'
--AND orders.PartnerID IN ('276', '281')
--AND Dateadded > (GETDATE()-180)
--and partnername like '%RST Brands%'
--and pap.city like '%Redlands%'
--and headers.ShipperName like '%MCCREARY MODERN%'
--and orders.DLName like '%Aarons%'
--AND partners.Partnername like '%Vanhunks%'
--and orders.PartnerPrimaryOrderID in ('902774665X', '9027741681'
--and ld.state = 'IN'
--and orders.PartnerID  in (74,415)


--);
CREATE UNIQUE CLUSTERED INDEX cx ON #opt_Keys_Eshipping_Orders (PartnerPrimaryOrderID);
SELECT JobRecID, PartnerID, PartnerPrimaryOrderID, OrderState, OrderStatus, JobType, ServiceProviderID, PUActualArrive, DLState, DLZipcode, DLActualArrive, ServiceLevel INTO #opt_Orders_Eshipping_Orders FROM dbo.tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Eshipping_Orders);
CREATE CLUSTERED INDEX cx ON #opt_Orders_Eshipping_Orders (PartnerPrimaryOrderID, JobType);
CREATE INDEX ix_jr ON #opt_Orders_Eshipping_Orders (JobRecID);
SELECT PartnerID, PartnerPrimaryOrderID, DateAdded, ShipperName, ServiceLevel INTO #opt_Headers_Eshipping_Orders FROM dbo.tagnet_AppointmentSPN_PartnerOrderHeaders WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Eshipping_Orders);
CREATE CLUSTERED INDEX cx ON #opt_Headers_Eshipping_Orders (PartnerPrimaryOrderID);
SELECT PartnerID, PartnerPrimaryOrderID, AddressType, Name, Address1, City, State, Zipcode INTO #opt_AddressPoints_Eshipping_Orders FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Eshipping_Orders);
CREATE CLUSTERED INDEX cx ON #opt_AddressPoints_Eshipping_Orders (PartnerPrimaryOrderID, AddressType);
SELECT PartnerID, PartnerPrimaryOrderID, ReferenceType, Reference INTO #opt_AddRefs_Eshipping_Orders FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences WHERE PartnerPrimaryOrderID IN (SELECT PartnerPrimaryOrderID FROM #opt_Keys_Eshipping_Orders);
CREATE CLUSTERED INDEX cx ON #opt_AddRefs_Eshipping_Orders (PartnerPrimaryOrderID, ReferenceType);
SELECT JobRecID, MovementDate, MovementCode, MovementFacilityId INTO #opt_MoveEvents_Eshipping_Orders FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM #opt_Orders_Eshipping_Orders);
CREATE CLUSTERED INDEX cx ON #opt_MoveEvents_Eshipping_Orders (JobRecID, MovementCode);
-- ===== original main query (only the table names changed) =====
Select
Partners.PartnerName,
Headers.ShipperName,
CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
Orders.PartnerPrimaryOrderID,
ld.Zipcode,
ul.zipcode,
UL.state,
Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],
MAX(ConfirmedDL.lastdl) as [Delivered],
CASE WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Return],
CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?]
FROM #opt_Orders_Eshipping_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN #opt_Headers_Eshipping_Orders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, PUActualArrive
FROM #opt_Orders_Eshipping_Orders
WHERE Jobtype = 'vendor_pickup'
AND OrderStatus !='Canceled/Ignore') as VP
ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM #opt_AddRefs_Eshipping_Orders
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM #opt_Orders_Eshipping_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, DLZipcode, OrderStatus
FROM #opt_Orders_Eshipping_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore') as DLstate
ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM #opt_MoveEvents_Eshipping_Orders a
INNER JOIN #opt_Orders_Eshipping_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID, origin.Address1
FROM #opt_AddressPoints_Eshipping_Orders origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM #opt_AddressPoints_Eshipping_Orders
WHERE Addresstype = 'UL') as UL
ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM #opt_Orders_Eshipping_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= DATEADD(DAY, -365, GETDATE())
and orders.ServiceLevel not in ('3Person Curbside','3Person Outside','3Person ROC','3Person ROC Deb Rem','3Person Threshold','3Person Unattended','3Person WG Assembly','3Person WG')

 

-- No Final Mile

/* and orders.PartnerID not in (91017,91016,91009,91008,91007,91006,9938,9937,9930,9929,
							 9923,9922,9919,9918,9917,9916,9898,9897,9886,9885,9880,
							 9879,9860,9859,9756,9754,9753,9750,9749,9678,9668,9667,
							 9664,9663,9304,9303,1017,1016,1009,1008,1007,1006,938,
							 937,930,929,923,922,919,918,917,916,898,897,886,885,
							 880,879,860,859,853,754,753,750,749,687,668,667,664,
							 663,353,303,733,734,735,736,737,738,739,740)*/

--BTX
--and orders.partnerid in (179,1098,1100,1102,1106,1108,1110,1112,1114,1116,1118,1120,1226)

--Crate
--and orders.partnerid in ('213','208','209','212','210','211', '272', '355', '274', '553', '355')


--Aafes
--and orders.partnerid in ('263')

--Abbyson 
--and orders.PartnerID in ('40', '335', '435', '439','1058','1059','1060','1061','1062','1063')

--Tempur Sealy
--and Orders.PartnerID IN('735', '737', '739')

--CornerStone
--AND orders.PartnerID in ('341', '343', '339','304', '811', '1252','1254')


-- Eshipping
and orders.PartnerID in (1008, 1072)

--WWE-Sair
--and orders.PartnerID in (1128,1130)

--Ghent
--and orders.PartnerID in (1140,1142)

-- DM
--and orders.PartnerID  in (779, 823, 825, 861, 863, 941, 1000, 1048, 1030, 1050, 1056)

-- Life Fitness
--and orders.PartnerID  in ( select partnerid from tagnet_AppointmentSPN_Partners where PartnerName like 'BTX-Life%')

-- Lovesac
--and orders.PartnerID  in  ( select partnerid from tagnet_AppointmentSPN_Partners where PartnerName like 'Lovesac%')

--and orders.partnerID in (1032)
--AND orders.PartnerID NOT IN('999','3','9263', '99')
--and orders.PartnerID in ('341', '343', '339','304', '811', '1252','1254')
--AND Orders.PartnerID in ('40', '335', '435', '439','1058','1059','1060','1061','1062','1063')
--AND Orders.PartnerID IN('809')
--AND Orders.PartnerID in ('813')
--AND Orders.PartnerID IN('721', '723')
--AND partners.Partnername in ('%Dania%', '%Scandinavian Designs%')
--AND headers.shippername in ('Rove', 'Four Hands', 'Houston Houston')
--and ld.Address1 like '%5600 Knot%'
--AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274', '553', '335')
--and orders.PartnerID in ('375', '377', '379', '381')
--and confirmedDL.lastdl is null
--and orders.PartnerID IN('735', '737', '739')
--and orders.PartnerID in ('607', '609')

--and orders.ServiceProviderID like '%NC014%'
--AND orders.PartnerID IN ('263')
--and notes.NoteCode = 'HO'
--AND orders.PartnerID IN ('276', '281')
--AND Dateadded > (GETDATE()-180)
--and partnername like '%RST Brands%'
--and pap.city like '%Redlands%'
--and headers.ShipperName like '%MCCREARY MODERN%'
--and orders.DLName like '%Aarons%'
--AND partners.Partnername like '%Vanhunks%'
--and orders.PartnerPrimaryOrderID in ('902774665X', '9027741681'
--and ld.state = 'IN'
--and orders.PartnerID  in (74,415)


--)

GROUP BY
Partners.PartnerName,
Headers.ShipperName,
ld.Zipcode,
ul.zipcode,
UL.state,
Ref.Reference,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
onbscan.onb,
ConfirmedDL.lastdl
ORDER BY Headers.DateAdded DESC
