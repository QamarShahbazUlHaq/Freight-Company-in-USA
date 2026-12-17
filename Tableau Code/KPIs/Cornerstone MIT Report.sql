-- Custom SQL extracted from Tableau workbook: Cornerstone MIT Report
-- Project: KPIs   Workbook ID: 5e08d844-316a-4e8e-a78f-269c1c1ced4e
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT

ord.partnerprimaryorderID,
ord.partnerid,
poh.reference1,
poh.reference2,
poh.dateadded,
pfi.pieces,
pfi.PiecesOnboarded,
CASE 
	WHEN MIN(vp.dlactualarrive) IS NULL
	THEN MIN(lh.PUActualArrive)
	ELSE MIN(vp.dlactualarrive)
END [Onboard]


FROM dbo.tagnet_appointmentSPN_Orders Ord

outer apply(select count(pfi.quantity) [Pieces], max(pfi.quantityonboarded) [PiecesOnboarded]
from tagnet_AppointmentSPN_PartnerFreightItems pfi
where ord.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID AND ord.partnerid = pfi.partnerid) pfi

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Ord.PartnerPrimaryOrderID

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, dlactualarrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype = 'vendor_pickup'
AND OrderState NOT IN (10,50,82)) vp
ON vp.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, PUActualArrive, DLActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype = 'linehaul') lh
ON lh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID


where ord.PartnerID = '304'
and ord.DLActualArrive is null
--and pfi.sku like ('Pending file')
--and ord.PartnerPrimaryOrderID = '304u900746'
--and lh.PUActualArrive is not null
and pfi.PiecesOnboarded !=0
and ord.partnerprimaryorderID not in (select partnerprimaryorderID
from dbo.tagnet_appointmentSPN_Orders
where orderstatus in  ('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN', 'Pickup Confirmed'))
and ord.jobtype = 'Delivery'
and ord.OrderStatus not in ('Canceled Delivery')
and ord.Orderstate NOT IN (10,50,82)
--and ord.DLActualArrive is null


group by 
ord.PartnerPrimaryOrderID,
ord.partnerid,
poh.reference1,
poh.reference2,
poh.dateadded,
pfi.pieces,
pfi.PiecesOnboarded
--,vp.dlActualArrive

having pfi.PiecesOnboarded << pfi.pieces

