-- Custom SQL extracted from Tableau workbook: Vendor Pickup Costs
-- Project: Transportation   Workbook ID: a39c9559-15c9-4666-bc3b-cf9968697e10
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
	par.PartnerName,
	ord.PartnerID,
	ord.PartnerReference2 [LoadID],
	vptracking.MasterLoadID [MasterLoadID],
	vptracking.Shipper [Origin],
	vptracking.Destination [Destination],
    pickup.puzipcode [Pickup Zipcode],
    delivery.DLZipcode [Delivery Zipcode],
	vptracking.Carrier [Carrier],

	--ISNULL(tracking.MasterLoadID, vptracking.MasterLoadID) [MasterLoadID],
	--ISNULL(tracking.Origin, vptracking.Shipper) [Origin],
	--ISNULL(tracking.Destination, vptracking.Destination) [Destination],
	--ISNULL(tracking.Carrier, vptracking.Carrier) [Carrier],

	--CASE WHEN tracking.Carrier is null THEN 'VP' ELSE 'LH' END [Type],
	spname.SPShortName [Carrier Name],

	/*STUFF((SELECT ', '+ ord2.ServiceProviderID
	FROM dbo.tagnet_AppointmentSPN_orders ord2
	WHERE ord2.PartnerReference2 = ord.PartnerReference2
	AND OrderState NOT IN(10,50,82)
	GROUP BY ord2.ServiceProviderID, ord2.PartnerReference2
	FOR xml PATH ('')), 1, 1, ''
	) ServiceProviders, '' ServiceProviders,*/

	COUNT(ord.partnerprimaryorderid) [Orders],
	SUM(ord.ServicePartnerPayTotal) [Load Cost],
	--SUM(Billed.InvoicedAmount) [Billed Cost],
	SUM(items.qbft) [QBFT],
	SUM(items.qob) [Onboaded Items],
	SUM(items.ActWeight) [Act Weight],
	--SUM(BillableWeight) [Billable Weight],


	vptracking.EstimatedLoadDate [Est Load],
	vptracking.ActualLoadDate [Act Load],
	vptracking.EstimatedOnboardDate [Est Unload],
	vptracking.CreatedAt [Created On],


	--ISNULL(tracking.EstimatedLoadDate, vptracking.EstimatedLoadDate) [Est Load],
	--ISNULL(tracking.ActualLoadDate, vptracking.ActualLoadDate) [Act Load],
	--ISNULL(tracking.EstimatedUnloadDate, vptracking.EstimatedOnboardDate) [Est Unload],
	--(CASE WHEN tracking.ActualUnloadDate is null THEN MAX(ord.dlactualarrive) ELSE tracking.ActualUnloadDate END) ActualUnloadDate,
	--ISNULL(tracking.CreatedAt, vptracking.CreatedAt) [Created On],
	miles.Distance

	FROM dbo.tagnet_AppointmentSPN_Orders ord
	
	INNER JOIN dbo.tagnet_appointmentSPN_Partners par ON
	par.partnerid = ord.partnerid

	INNER JOIN dbo.tagnet_appointmentSPN_Partnerorderheaders poh ON
	poh.partnerprimaryorderid = ord.partnerprimaryorderid

	LEFT JOIN dbo.tagnet_AppointmentSPN_Vendor_Pickup_Tracking vptracking ON
	vptracking.LoadID = ord.PartnerReference2

	--LEFT JOIN dbo.tagnet_AppointmentSPN_LoadTracking tracking ON
	--tracking.LoadID = ord.PartnerReference2

	OUTER APPLY (SELECT TOP 1 SPShortName
	FROM dbo.tagnet_AppointmentSPN_ServiceProviders spname
	WHERE --tracking.Carrier = spname.ServiceProviderID OR
	vptracking.Carrier = spname.ServiceProviderID) spname
	

	LEFT JOIN (SELECT PartnerPrimaryOrderID, 
	CASE WHEN SUM(qbft) = 0 OR SUM(qbft) IS NULL THEN 60 ELSE SUM(Qbft) END qbft,
	CASE WHEN SUM(quantityonboarded) = 0 OR SUM(quantityonboarded) IS NULL THEN 1 ELSE SUM(quantityonboarded) END qob,
	SUM(weight) ActWeight
	FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems
	GROUP BY PartnerPrimaryOrderID) items ON
	items.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	LEFT JOIN (SELECT
	PartnerPrimaryOrderID,
	MAX(TotalWeight) BillableWeight
	FROM dbo.tagnet_AppointmentSPN_Orders
	WHERE JobType = 'delivery'
	GROUP BY PartnerPrimaryOrderID) WGT
	ON Ord.PartnerPrimaryOrderID = WGT.PartnerPrimaryOrderID

    /*left join (select puzipcode, DLZipcode, partnerprimaryOrderID
    FROM dbo.tagnet_AppointmentSPN_Orders ore
    where JobType IN('LINEHAUL', 'vendor_pickup')) zip
    on zip.partnerprimaryOrderID = ord.partnerprimaryOrderID*/

	--LEFT JOIN (SELECT PartnerPrimaryOrderID,PartnerReference2, SUM(ServicePartnerPayTotal) InvoicedAmount
	--FROM dbo.tagnet_AppointmentSPN_Orders
	--WHERE BillingStatusCode = 'I'
	--AND JobType IN('LINEHAUL', 'vendor_pickup')
	--Group BY PartnerPrimaryOrderID,PartnerReference2) Billed ON
	--Billed.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	--AND Billed.PartnerReference2 = ord.PartnerReference2

	LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
	FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
	WHERE ReferenceType = 'TG') as Ref
	ON Ord.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

	OUTER APPLY ( SELECT TOP 1 mile.Distance
				FROM dbo.tagnet_AppointmentSPN_LoadDistance mile
				WHERE mile.Distance is not null
				AND mile.LoadID = ord.PartnerReference2
				) miles

    outer apply (select top 1 ore.puzipcode
    from dbo.tagnet_AppointmentSPN_orders ore
    where jobtype in('LINEHAUL', 'vendor_pickup')
    and ore.PartnerReference2 = ord.PartnerReference2) pickup

     outer apply (select top 1 ore.dlzipcode
    from dbo.tagnet_AppointmentSPN_orders ore
    where jobtype in('LINEHAUL', 'vendor_pickup')
    and ore.PartnerReference2 = ord.PartnerReference2) delivery


	WHERE ord.JobType IN('LINEHAUL', 'vendor_pickup')
	AND ord.orderstate  NOT IN (10,50,82)
	AND ord.PartnerID not IN('1','3','999')
	AND Carrier <<>> 'ASN'
	--AND (tracking.CreatedAt >>= @StartDate OR vptracking.CreatedAt >>= @StartDate)
	--AND ord.PartnerReference2 = 'T211004-00009'
	AND vptracking.EstimatedOnboardDate >>= CAST(<[Parameters].[Parameter 1]> as date)
	AND vptracking.EstimatedOnboardDate << DATEADD(DAY,1,CAST(<[Parameters].[Parameter 2]> as date))
    --and vptracking.estimatedonboarddate >>= '2023-04-22'
        and par.partnername not in ('DISNEY-INTERNAL LINEHAUL COST TRACKING')

	GROUP BY
	par.PartnerName,
	ord.PartnerID,
	ord.PartnerReference2,
	--tracking.Origin,
	--tracking.Destination,
	--tracking.Carrier,
	spname.SPShortName,

	--tracking.EstimatedLoadDate,
	--tracking.ActualLoadDate,
	--tracking.EstimatedUnloadDate,
	--tracking.ActualUnloadDate,
	--tracking.CreatedAt,
	--tracking.MasterLoadID,
	vptracking.Shipper,
	vptracking.Destination,
	vptracking.Carrier,
	vptracking.EstimatedLoadDate,
	vptracking.ActualLoadDate,
	vptracking.EstimatedOnboardDate,
	vptracking.CreatedAt,
	vptracking.MasterLoadID,
	miles.Distance,
    pickup.PUZipcode,
    delivery.dlzipcode


	--order by tracking.ActualUnloadDate desc

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
	par.PartnerName,
	ord.PartnerID,
	ord.PartnerReference2 [LoadID],
	vptracking.MasterLoadID [MasterLoadID],
	vptracking.Shipper [Origin],
	vptracking.Destination [Destination],
    pickup.puzipcode [Pickup Zipcode],
    delivery.DLZipcode [Delivery Zipcode],
	vptracking.Carrier [Carrier],

	--ISNULL(tracking.MasterLoadID, vptracking.MasterLoadID) [MasterLoadID],
	--ISNULL(tracking.Origin, vptracking.Shipper) [Origin],
	--ISNULL(tracking.Destination, vptracking.Destination) [Destination],
	--ISNULL(tracking.Carrier, vptracking.Carrier) [Carrier],

	--CASE WHEN tracking.Carrier is null THEN 'VP' ELSE 'LH' END [Type],
	spname.SPShortName [Carrier Name],

	/*STUFF((SELECT ', '+ ord2.ServiceProviderID
	FROM dbo.tagnet_AppointmentSPN_orders ord2
	WHERE ord2.PartnerReference2 = ord.PartnerReference2
	AND OrderState NOT IN(10,50,82)
	GROUP BY ord2.ServiceProviderID, ord2.PartnerReference2
	FOR xml PATH ('')), 1, 1, ''
	) ServiceProviders, '' ServiceProviders,*/

	COUNT(ord.partnerprimaryorderid) [Orders],
	SUM(ord.ServicePartnerPayTotal) [Load Cost],
	--SUM(Billed.InvoicedAmount) [Billed Cost],
	SUM(items.qbft) [QBFT],
	SUM(items.qob) [Onboaded Items],
	SUM(items.ActWeight) [Act Weight],
	--SUM(BillableWeight) [Billable Weight],


	vptracking.EstimatedLoadDate [Est Load],
	vptracking.ActualLoadDate [Act Load],
	vptracking.EstimatedOnboardDate [Est Unload],
	vptracking.CreatedAt [Created On],


	--ISNULL(tracking.EstimatedLoadDate, vptracking.EstimatedLoadDate) [Est Load],
	--ISNULL(tracking.ActualLoadDate, vptracking.ActualLoadDate) [Act Load],
	--ISNULL(tracking.EstimatedUnloadDate, vptracking.EstimatedOnboardDate) [Est Unload],
	--(CASE WHEN tracking.ActualUnloadDate is null THEN MAX(ord.dlactualarrive) ELSE tracking.ActualUnloadDate END) ActualUnloadDate,
	--ISNULL(tracking.CreatedAt, vptracking.CreatedAt) [Created On],
	miles.Distance

	FROM dbo.tagnet_AppointmentSPN_Orders ord
	
	INNER JOIN dbo.tagnet_appointmentSPN_Partners par ON
	par.partnerid = ord.partnerid

	INNER JOIN dbo.tagnet_appointmentSPN_Partnerorderheaders poh ON
	poh.partnerprimaryorderid = ord.partnerprimaryorderid

	LEFT JOIN dbo.tagnet_AppointmentSPN_Vendor_Pickup_Tracking vptracking ON
	vptracking.LoadID = ord.PartnerReference2

	--LEFT JOIN dbo.tagnet_AppointmentSPN_LoadTracking tracking ON
	--tracking.LoadID = ord.PartnerReference2

	OUTER APPLY (SELECT TOP 1 SPShortName
	FROM dbo.tagnet_AppointmentSPN_ServiceProviders spname
	WHERE --tracking.Carrier = spname.ServiceProviderID OR
	vptracking.Carrier = spname.ServiceProviderID) spname
	

	LEFT JOIN (SELECT PartnerPrimaryOrderID, 
	CASE WHEN SUM(qbft) = 0 OR SUM(qbft) IS NULL THEN 60 ELSE SUM(Qbft) END qbft,
	CASE WHEN SUM(quantityonboarded) = 0 OR SUM(quantityonboarded) IS NULL THEN 1 ELSE SUM(quantityonboarded) END qob,
	SUM(weight) ActWeight
	FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems
	GROUP BY PartnerPrimaryOrderID) items ON
	items.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	LEFT JOIN (SELECT
	PartnerPrimaryOrderID,
	MAX(TotalWeight) BillableWeight
	FROM dbo.tagnet_AppointmentSPN_Orders
	WHERE JobType = 'delivery'
	GROUP BY PartnerPrimaryOrderID) WGT
	ON Ord.PartnerPrimaryOrderID = WGT.PartnerPrimaryOrderID

    /*left join (select puzipcode, DLZipcode, partnerprimaryOrderID
    FROM dbo.tagnet_AppointmentSPN_Orders ore
    where JobType IN('LINEHAUL', 'vendor_pickup')) zip
    on zip.partnerprimaryOrderID = ord.partnerprimaryOrderID*/

	--LEFT JOIN (SELECT PartnerPrimaryOrderID,PartnerReference2, SUM(ServicePartnerPayTotal) InvoicedAmount
	--FROM dbo.tagnet_AppointmentSPN_Orders
	--WHERE BillingStatusCode = 'I'
	--AND JobType IN('LINEHAUL', 'vendor_pickup')
	--Group BY PartnerPrimaryOrderID,PartnerReference2) Billed ON
	--Billed.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	--AND Billed.PartnerReference2 = ord.PartnerReference2

	LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
	FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
	WHERE ReferenceType = 'TG') as Ref
	ON Ord.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

	OUTER APPLY ( SELECT TOP 1 mile.Distance
				FROM dbo.tagnet_AppointmentSPN_LoadDistance mile
				WHERE mile.Distance is not null
				AND mile.LoadID = ord.PartnerReference2
				) miles

    outer apply (select top 1 ore.puzipcode
    from dbo.tagnet_AppointmentSPN_orders ore
    where jobtype in('LINEHAUL', 'vendor_pickup')
    and ore.PartnerReference2 = ord.PartnerReference2) pickup

     outer apply (select top 1 ore.dlzipcode
    from dbo.tagnet_AppointmentSPN_orders ore
    where jobtype in('LINEHAUL', 'vendor_pickup')
    and ore.PartnerReference2 = ord.PartnerReference2) delivery


	WHERE ord.JobType IN('LINEHAUL', 'vendor_pickup')
	AND ord.orderstate  NOT IN (10,50,82)
	AND ord.PartnerID not IN('1','3','999')
	AND Carrier <<>> 'ASN'
	--AND (tracking.CreatedAt >>= @StartDate OR vptracking.CreatedAt >>= @StartDate)
	--AND ord.PartnerReference2 = 'T211004-00009'
	AND vptracking.EstimatedOnboardDate >>= CAST(<[Parameters].[Parameter 1]> as date)
	AND vptracking.EstimatedOnboardDate << DATEADD(DAY,1,CAST(<[Parameters].[Parameter 2]> as date))
    --and vptracking.estimatedonboarddate >>= '2023-04-22'
        and par.partnername not in ('DISNEY-INTERNAL LINEHAUL COST TRACKING')

	GROUP BY
	par.PartnerName,
	ord.PartnerID,
	ord.PartnerReference2,
	--tracking.Origin,
	--tracking.Destination,
	--tracking.Carrier,
	spname.SPShortName,

	--tracking.EstimatedLoadDate,
	--tracking.ActualLoadDate,
	--tracking.EstimatedUnloadDate,
	--tracking.ActualUnloadDate,
	--tracking.CreatedAt,
	--tracking.MasterLoadID,
	vptracking.Shipper,
	vptracking.Destination,
	vptracking.Carrier,
	vptracking.EstimatedLoadDate,
	vptracking.ActualLoadDate,
	vptracking.EstimatedOnboardDate,
	vptracking.CreatedAt,
	vptracking.MasterLoadID,
	miles.Distance,
    pickup.PUZipcode,
    delivery.dlzipcode


	--order by tracking.ActualUnloadDate desc

