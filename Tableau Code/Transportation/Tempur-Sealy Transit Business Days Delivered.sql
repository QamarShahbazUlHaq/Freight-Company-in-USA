-- Custom SQL extracted from Tableau workbook: Tempur-Sealy Transit Business Days Delivered
-- Project: Transportation   Workbook ID: f39c0467-3b64-4e90-8a06-d3dd83fea526
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
select orders.partnerprimaryorderid,
rte.Route,
poh.partnerid,
poh.DateAdded,
onbdate.onb [Onboard],
--note.fanote,
case when note.fanote >> MAX(orders.DLActualArrive) then MAX(orders.DLActualArrive) else note.fanote end  [First Availble (FA)],
isnull(tpx.leg1_d1, isnull(asn.asn_date,poh.dateadded)) asn_date,
MAX(orders.DLActualArrive) [Delivered],
orders.serviceproviderid [FCP],
convert(float, miles.note) as miles,
--datediff(d, poh.DateAdded, onbdate.onb) as [Avg DateAdded To Onboard Days (C)],
dbo.fn_diff_business_days( poh.DateAdded, onbdate.onb) [Avg DateAdded To Onboard Days (B)],
--substring(mi.note,1,(len(mi.note)-3)) as miles,
--datediff(d, asn.asn_date, onbdate.onb ) [Avg ASN To Onboard Days (C)],
dbo.fn_diff_business_days( asn.asn_date, onbdate.onb) [Avg ASN To Onboard Days (B)],
--datediff(d, onbdate.onb, (case when note.fanote >> MAX(orders.DLActualArrive) then MAX(orders.DLActualArrive) else note.fanote end)) [Avg Onboard To FA Days (C)],
dbo.fn_diff_business_days(onbdate.onb, (case when note.fanote >> MAX(orders.DLActualArrive) then MAX(orders.DLActualArrive) else note.fanote end)) [Avg Onboard To FA Days (B)],

--datediff(d, onbdate.onb, MAX(orders.DLActualArrive) ) [Avg Onboard To Delivery Days (C)],
dbo.fn_diff_business_days(onbdate.onb, MAX(orders.DLActualArrive)) [Avg Onboard To Delivery Days (B)],

case when MAX(orders.DLActualArrive) is not null then 'Delivered' else 'Not Delivered' end as [D/ND],
case when onbdate.onb is not null then 'Onboarded' else 'Not Onboarded' end as [O/NO]




from tagnet_AppointmentSPN_Orders orders

join tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
join tagnet_AppointmentSPN_PartnerOrderAdditionalReferences por on por.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
OUTER APPLY(
		SELECT MIN(ome.movementdate) onb
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
    WHERE ORD.PARTNERID = ORDERS.PARTNERID
    AND ord.partnerprimaryorderid =  Orders.partnerprimaryorderid
    AND  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
        AND MovementCode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
        
    GROUP BY partnerprimaryorderid) Onbdate


/*OUTER APPLY (SELECT TOP 1
        pon.partnerprimaryorderid, pon.note
    FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
    WHERE ORDers.PartnerID = PON.PartnerID
    AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
    AND notecode = 'Distance'
        
) mi*/

outer apply (select top 1 por.reference as note
from dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences por
where por.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
and por.ReferenceType = 'MIL'
)miles

outer apply (select top 1
        substring(ordn.note, 23, 11) note
    from dbo.tagnet_appointmentSPN_ordernotes ordn
    where ordn.partnerid = orders.PartnerID
        and ordn.partnerprimaryorderId = orders.partnerprimaryorderID
        and username in ('TAGNET')
        and ordn.notecode = 'FA'
    --and 
    ORDER BY ordn.notedate) fa

outer apply (SELECT top 1  eta.PartnerPrimaryOrderID, eta.ArrivalDateB asn_date
FROM dbo.tagnet_AppointmentSPN_ETA eta
WHERE Scan = 'TRACKING'
and eta.partnerprimaryorderid = orders.PartnerPrimaryOrderID
) asn 

outer apply (select top 1 ord.serviceproviderid as fcp
from tagnet_AppointmentSPN_Orders ord
where ord.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
and ord.jobtype = 'Delivery'
  AND ord.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)
order by ord.DLActualArrive desc
) fcp





outer apply ( select (fa.FADate) fanote

from tagnet_AppointmentSPN_FADate fa

where fa.partnerprimaryorderid = orders.PartnerPrimaryOrderID
) note

outer apply (select a.route 
FROM tagnet_Geo_Zipcode2RouteSPN a
where a.zipcode = orders.DLZipcode
and a.ServiceProviderID = orders.ServiceProviderID 
and orders.JobType = 'Delivery'
/*and  orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''*/

) rte


outer apply( select tpx.leg1_d1
from dbo.TPX_TRACKING tpx
where orders.PartnerReference1 = tpx.LEG2_SID

) tpx


where Orders.PartnerID IN ('735', '737', '739')
and orders.JobType IN('Delivery')

and miles.note is not null
AND orders.orderstate IN(5)
AND OrderState NOT IN (10,50,82)
and orders.dlactualarrive is not null
and cast(orders.DLActualArrive as date) >>= <[Parameters].[Parameter 1]>
and cast(orders.DLActualArrive as date) <<= <[Parameters].[Parameter 2]>
--and por.ReferenceType = 'IsReturn'
--and por.Reference = 'False'
--and orders.PartnerPrimaryOrderID = '737U1681990'
--and onbdate.onb >>= '2023-10-01'
--and onbdate.onb << getdate()
  AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
    FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <<>> ''
)



group by
orders.partnerprimaryorderid,
rte.route,
poh.DateAdded,
tpx.leg1_d1,
note.fanote,
poh.partnerid,
onbdate.onb,
miles.note,
asn.asn_date,
--mi.note,
--fa.note,
orders.ServiceProviderID

