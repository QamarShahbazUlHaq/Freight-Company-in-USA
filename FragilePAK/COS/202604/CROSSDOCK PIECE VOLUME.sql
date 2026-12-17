--CROSSDOCK PIECE VOLUME (MULTIPLE XD PER UNIQUE ORDER)

SELECT ome.MovementFacilityId, ---movementcode, 
COUNT( DISTINCT ome.MovementItem)
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
INNER JOIN dbo.tagnet_AppointmentSPN_Orders ord on ord.jobrecid = ome.JobRecID
WHERE ord.PartnerID NOT IN('999','3')
AND movementcode = 'settruckload'
AND ome.MovementFacilityId IN( 'CA099','GA099','IN099','PA099', 'TX099', 'CA047','CA001', 'CA032', 'WA001')
AND ome.MovementDate >= '2026-03-01' 
AND ome.MovementDate <= '2026-03-31 23:59:59.999'

GROUP BY ome.MovementFacilityId---, movementcode
order by MovementFacilityId
