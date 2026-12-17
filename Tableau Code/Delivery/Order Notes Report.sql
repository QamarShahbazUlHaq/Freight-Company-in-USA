-- Custom SQL extracted from Tableau workbook: Order Notes Report
-- Project: Delivery   Workbook ID: d8b7b39d-a139-4b96-b3f7-e31cc5e3f4d0
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT

    notes.partnerprimaryorderID,
    notes.partnerID,
    part.partnername,
    orde.ServiceProviderID as FC,
    notes.note,
    notes.NoteDate,
    poh.dateadded,
    notes.notecode,
    notes.username,
    os.OrderStatus,
    cast(os.DLActualArrive as date) [Delivery Date]

from dbo.tagnet_AppointmentSPN_OrderNotes notes

    join dbo.tagnet_AppointmentSPN_Partners part
    on part.PartnerID = notes.PartnerID

    join dbo.tagnet_AppointmentSPN_Partnerorderheaders poh
    on poh.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID


    --join dbo.tagnet_AppointmentSPN_Orders ord
    --on ord.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID

outer apply (select top 1
        orders.orderstatus, orders.DLActualArrive
    from dbo.tagnet_AppointmentSPN_Orders orders
    where orders.jobtype = 'Delivery'
        and orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
        and orders.orderstate not in(10,50,62,82)
        order by orders.createddate desc
) os

outer apply (select top 1
        o.serviceproviderID
    from tagnet_AppointmentSPN_Orders o
    where o.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
and o.jobtype = 'Delivery'
        AND o.ServiceProviderID NOT IN (
    SELECT ServiceProviderID
        FROM tagnet_AppointmentSPN_ServiceProviders
        WHERE ISNULL(MasterSPCode, '' ) <<>> ''
    --order by o.ServiceProviderID 
)) orde

WHERE notes.notedate >>= <[Parameters].[Parameter 2]>
and notes.notedate << DATEADD(d, 1, <[Parameters].[Parameter 3]>)

group by 
notes.noteid,
notes.partnerprimaryorderID,
notes.partnerID,
part.partnername,
notes.username,
notes.note,
notes.NoteDate,
orde.serviceproviderid,
poh.dateadded,
notes.notecode,
os.OrderStatus,
cast(os.DLActualArrive as date)

