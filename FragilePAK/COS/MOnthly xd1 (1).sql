--CROSSDOCK ORDER VOLUME (MULTIPLE XD PER UNIQUE ORDER)


SELECT serviceproviderID, COUNT(DISTINCT partnerprimaryorderID)
FROM dbo.tagnet_appointmentSPN_Orders
WHERE CreatedDate between '2026-02-01' and '2026-02-28 23:59:59.999'
AND jobtype = 'Crossdock'
AND OrderState NOT IN (10,50,82)
AND serviceproviderid IN(
'CA001',
'CA032',
'CA047',
'CA099',
'GA099',
'IN099',
'PA099',
'TX099',
'WA001'--,
--'GA002',
--'NJ006',
--'MD001',
--'CA004'
)
GROUP BY serviceproviderID
order by ServiceProviderID 