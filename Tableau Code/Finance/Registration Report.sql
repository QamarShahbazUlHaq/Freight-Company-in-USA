-- Custom SQL extracted from Tableau workbook: Registration Report
-- Project: Finance   Workbook ID: 1765e822-0035-4cfa-852b-fc7ba72c1580
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
Select
Partners.PartnerName,
ISNULL(pmp.MasterPartnerName, Partners.PartnerName) [MasterName],

CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
Orders.PartnerPrimaryOrderID,
consignee.DLName,
consignee.DLState,
consignee.DLZipcode,
fcp.fcp,

Headers.DateAdded,
case when onbscan.onb is not null then 'Onboarded' else 'Not Onboarded' end as [Onboard]

FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerID2MasterPartner pmp
on pmp.PartnerID = orders.partnerid

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID


LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID


LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

/*outer apply (select ord.DLZipcode, ord.DLName, ord.DLState
from tagnet_AppointmentSPN_Orders ord
where ord.partnerprimaryorderID = orders.partnerprimaryorderID
and ord.jobtype = 'Delivery'
) consignee*/

left join (select ord.DLZipcode, ord.DLName, ord.DLState, ord.PartnerPrimaryOrderID
from tagnet_AppointmentSPN_Orders ord
where ord.jobtype = 'Delivery'
) consignee on consignee.partnerprimaryorderID = orders.partnerprimaryorderID

outer apply( select top 1 ord.serviceproviderID as fcp
from tagnet_AppointmentSPN_Orders ord
where ord.partnerprimaryorderID = orders.partnerprimaryorderID
and ord.jobtype = 'Delivery'
AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
))fcp



WHERE OrderState NOT IN (10,50,82)
and orders.PartnerID NOT IN('999','3','9263', '99')
AND Dateadded >>= <[Parameters].[Parameter 1]>
and Dateadded <<= <[Parameters].[Parameter 2]>
--AND Dateadded >> (GETDATE()-1200)
--AND orders.ServiceLevel NOT IN('Will Call', 'Return', 'Handling Fee', 'Swap Out')
and orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)

GROUP BY
Partners.PartnerName,
Headers.ShipperName,
ld.Zipcode,
Ref.Reference,
consignee.DLName,
consignee.DLState,
consignee.DLZipcode,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
fcp.fcp,
onbscan.onb,
pmp.MasterPartnerName

