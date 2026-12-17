-- Custom SQL extracted from Tableau workbook: Customer Invoice Report
-- Project: Finance   Workbook ID: 5edd28b2-8b48-40f1-9d28-a6b4486330a2
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 
        par.partnername,
        par.partnerid,
	cops.HIInvoiceNo InvoiceNo,
        cops.customernumber,
	j2c.COPSControlNumber ControlNumber,
	ord.PartnerPrimaryOrderID,
	poh.Reference1,
	poh.Reference2,
	CAST(poh.DateAdded as date) DateAdded,
	CAST(onb.minob as date) [Onboard/FirstScan],
	CAST(dl.maxdl as date) POD,
	CAST(Cops.HIInvoiceDate as date) InvoiceDate,
	ld.city [OR City],
	ld.state [OR State],
	ld.zipcode [OR Zip],
	ul.city [DL City],
	ul.state [DL State],
	ul.zipcode [DL Zip],

	/*ISNULL(
		STUFF((SELECT ', '+ ord2.ServiceLevel
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
			FOR xml PATH ('')), 1, 1, ''),

		STUFF((SELECT ', '+ ord2.ServiceLevel
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'pickup'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
			FOR xml PATH ('')), 1, 1, '')
	) ServiceLevel,*/

	ISNULL(
		STUFF((SELECT ', '+ ord2.ServiceProviderID
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
			FOR xml PATH ('')), 1, 1, ''),

		STUFF((SELECT ', '+ ord2.ServiceProviderID
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'pickup'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
			FOR xml PATH ('')), 1, 1, '')
	) ServiceProviderID,

	pfi.QuantityOnboarded OnbPieces,
	pfi.Weight Weight,
	pfi.Qbft CubicFeet,
	isnull(oer.FinalCuFt, pfi.qbft) [Cubiscan],
	
	Cops.Total [Total] ,
	--SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
	SUM(ISNULL(RevenueBaseRate,0)) Base, 
	SUM(ISNULL(oa.Transportation,0)) Transportation,
	SUM(ISNULL(RevenueBeyond,0)) Beyond,
	SUM(ISNULL(RevenueFSC,0)) As FSC,
	--SUM(ISNULL(RevenueTechnology,0)) Other,
	
	
	
	--sum(isnull(RevenueAddOns,0)) AddOns,
	
	
	--SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,
	sum(isnull(oacc.aca,0)) AdditonalLabor,
	sum(isnull(oacc2.aca,0)) Attempt,
	sum(isnull(oacc3.aca,0)) DimReweigh,
	sum(isnull(oacc4.aca,0)) Disposal,
	sum(isnull(oacc8.aca,0)) [Mattress Disposal],
	
	sum(isnull(oacc7.aca,0)) Packaging,
	
	sum(isnull(oacc9.aca,0)) Redelivery,
	sum(isnull(oacc10.aca,0)) [Small Truck],
	sum(isnull(oacc11.aca,0)) Stairs,
	sum(isnull(oacc12.aca,0)) Storage,
	sum(isnull(oacc14.aca,0)) [Time On Site],
	sum(isnull(oacc13.aca,0)) [Time Stop],
	
	sum(isnull(oacc6.aca,0)) TransportationSurcharge,
	sum(isnull(oacc5.aca,0)) Others
	

	--mi.Note

	FROM tagnet_AppointmentSPN_Orders ord

	LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par on par.PartnerID = ord.partnerID

	LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c on j2c.JobRecID = ord.JobRecID

	LEFT JOIN (SELECT b.JobRecID, 
			SUM(a.AccessorialRevenueAmount) Transportation
			FROM tagnet_AppointmentSPN_OrderAccessorials a
			INNER JOIN tagnet_AppointmentSPN_Orders b on b.JobRecID = a.JobRecID
			WHERE  a.AccessorialCode = 'Transportation'
			GROUP BY b.JobRecID
		) oa on oa.JobRecID = ord.jobrecid
	
	JOIN (SELECT ControlNumber,
                        customernumber,
			HIInvoiceDate,
			HIInvoiceNo,
			RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11 Total
			FROM dbo.tagnet_COPS_OrderFile
			WHERE StatusCode = 'H'
			AND (RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11) != 0
		
			AND HIInvoiceDate >>= <[Parameters].[Parameter 1]>
			AND HIInvoiceDate << <[Parameters].[Parameter 2]>
		) cops on cops.ControlNumber = j2c.COPSControlNumber

	LEFT JOIN (SELECT partnerprimaryorderid, 
			AddressType, 
			Name, 
			City, 
			State, 
			Zipcode
			FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
			WHERE Addresstype = 'LD'
		) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

	LEFT JOIN (SELECT partnerprimaryorderid, 
			AddressType, 
			Name, 
			City, 
			State, 
			Zipcode
			FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
			WHERE Addresstype = 'UL'
		) UL on ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

	LEFT JOIN (SELECT 
			partnerprimaryorderid,
			SUM(QuantityOnboarded) QuantityOnboarded,
			SUM(Weight) Weight,
			SUM(Qbft) Qbft
			FROM tagnet_AppointmentSPN_PartnerFreightItems
			GROUP BY partnerprimaryorderid
		) pfi on pfi.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) maxdl
			FROM tagnet_AppointmentSPN_Orders
			WHERE jobtype  = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY PartnerPrimaryOrderID
		) dl on dl.partnerprimaryorderid = ord.partnerprimaryorderid

	LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob 
		FROM tagnet_AppointmentSPN_OrderMovementEvents ome
		JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID 
		--WHERE MovementCode = 'SetOnboardScan'
		GROUP BY PartnerPrimaryOrderID
		) onb on onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	/*OUTER APPLY (SELECT TOP 1 pon.partnerprimaryorderid, pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE notecode = 'Distance'
	AND ord.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
	) mi*/

	left join (select PartnerPrimaryOrderID, sum(FinalCuFt) FinalCuFt
	 FROM dbo.tagnet_Cubiscan_FreightDIMS oer
	 group by PartnerPrimaryOrderId
	 ) oer on oer.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Additional Labor') oacc

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Attempt') oacc2

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'DIM Reweigh') oacc3

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	 --AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Disposal') oacc4

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Transportation Surcharge') oacc6


	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Packaging') oacc7

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Mattress Disposal') oacc8

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Redelivery') oacc9

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Small Truck') oacc10

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Stairs') oacc11

	  outer apply (select sum(AccessorialRevenueAmount*AccessorialQty) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Storage') oacc12

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Time Stop') oacc13

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Time on site') oacc14

	 --packaging
	 --mattress disposal
	
	 --redelivery
	 --small truck
	 --Stairs
	 --Storage
	 --Time Stop 


	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode not in  ('Disposal', 'DIM Reweigh','Attempt','Additional Labor', 'Transportation', 'Transportation Surcharge', 'Packaging', 'Mattress Disposal', 'Redelivery', 'Small Truck', 'Stairs', 'Storage', 'Time Stop', 'Time on site')) oacc5

	
	--WHERE ord.PartnerPrimaryOrderID = '40U13279'

	--cubiscan registered column and billing column
	--Accessorials break them out 
	--Tableau Report

	GROUP BY 
        par.partnername,
        par.partnerid,
	cops.HIInvoiceNo,
	j2c.COPSControlNumber,
	ord.PartnerPrimaryOrderID,
	dl.maxdl,
	onb.minob,
	poh.DateAdded,
	poh.Reference1,
	poh.Reference2,
        cops.customernumber,
	ld.city,
	ld.state,
	ld.zipcode,
	ul.city,
	ul.state,
	ul.zipcode,
	pfi.QuantityOnboarded,
	pfi.Weight,
	oer.FinalCuFt,
	pfi.Qbft,
	Cops.HIInvoiceDate,
	Cops.Total
	--mi.Note

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 
        par.partnername,
        par.partnerid,
	cops.HIInvoiceNo InvoiceNo,
        cops.customernumber,
	j2c.COPSControlNumber ControlNumber,
	ord.PartnerPrimaryOrderID,
	poh.Reference1,
	poh.Reference2,
	CAST(poh.DateAdded as date) DateAdded,
	CAST(onb.minob as date) [Onboard/FirstScan],
	CAST(dl.maxdl as date) POD,
	CAST(Cops.HIInvoiceDate as date) InvoiceDate,
	ld.city [OR City],
	ld.state [OR State],
	ld.zipcode [OR Zip],
	ul.city [DL City],
	ul.state [DL State],
	ul.zipcode [DL Zip],

	/*ISNULL(
		STUFF((SELECT ', '+ ord2.ServiceLevel
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
			FOR xml PATH ('')), 1, 1, ''),

		STUFF((SELECT ', '+ ord2.ServiceLevel
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'pickup'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
			FOR xml PATH ('')), 1, 1, '')
	) ServiceLevel,*/

	ISNULL(
		STUFF((SELECT ', '+ ord2.ServiceProviderID
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
			FOR xml PATH ('')), 1, 1, ''),

		STUFF((SELECT ', '+ ord2.ServiceProviderID
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'pickup'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
			FOR xml PATH ('')), 1, 1, '')
	) ServiceProviderID,

	pfi.QuantityOnboarded OnbPieces,
	pfi.Weight Weight,
	pfi.Qbft CubicFeet,
	isnull(oer.FinalCuFt, pfi.qbft) [Cubiscan],
	
	Cops.Total [Total] ,
	--SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
	SUM(ISNULL(RevenueBaseRate,0)) Base, 
	SUM(ISNULL(oa.Transportation,0)) Transportation,
	SUM(ISNULL(RevenueBeyond,0)) Beyond,
	SUM(ISNULL(RevenueFSC,0)) As FSC,
	--SUM(ISNULL(RevenueTechnology,0)) Other,
	
	
	
	--sum(isnull(RevenueAddOns,0)) AddOns,
	
	
	--SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,
	sum(isnull(oacc.aca,0)) AdditonalLabor,
	sum(isnull(oacc2.aca,0)) Attempt,
	sum(isnull(oacc3.aca,0)) DimReweigh,
	sum(isnull(oacc4.aca,0)) Disposal,
	sum(isnull(oacc8.aca,0)) [Mattress Disposal],
	
	sum(isnull(oacc7.aca,0)) Packaging,
	
	sum(isnull(oacc9.aca,0)) Redelivery,
	sum(isnull(oacc10.aca,0)) [Small Truck],
	sum(isnull(oacc11.aca,0)) Stairs,
	sum(isnull(oacc12.aca,0)) Storage,
	sum(isnull(oacc14.aca,0)) [Time On Site],
	sum(isnull(oacc13.aca,0)) [Time Stop],
	
	sum(isnull(oacc6.aca,0)) TransportationSurcharge,
	sum(isnull(oacc5.aca,0)) Others
	

	--mi.Note

	FROM tagnet_AppointmentSPN_Orders ord

	LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par on par.PartnerID = ord.partnerID

	LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c on j2c.JobRecID = ord.JobRecID

	LEFT JOIN (SELECT b.JobRecID, 
			SUM(a.AccessorialRevenueAmount) Transportation
			FROM tagnet_AppointmentSPN_OrderAccessorials a
			INNER JOIN tagnet_AppointmentSPN_Orders b on b.JobRecID = a.JobRecID
			WHERE  a.AccessorialCode = 'Transportation'
			GROUP BY b.JobRecID
		) oa on oa.JobRecID = ord.jobrecid
	
	JOIN (SELECT ControlNumber,
                        customernumber,
			HIInvoiceDate,
			HIInvoiceNo,
			RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11 Total
			FROM dbo.tagnet_COPS_OrderFile
			WHERE StatusCode = 'H'
			AND (RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11) != 0
		
			AND HIInvoiceDate >>= <[Parameters].[Parameter 1]>
			AND HIInvoiceDate << <[Parameters].[Parameter 2]>
		) cops on cops.ControlNumber = j2c.COPSControlNumber

	LEFT JOIN (SELECT partnerprimaryorderid, 
			AddressType, 
			Name, 
			City, 
			State, 
			Zipcode
			FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
			WHERE Addresstype = 'LD'
		) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

	LEFT JOIN (SELECT partnerprimaryorderid, 
			AddressType, 
			Name, 
			City, 
			State, 
			Zipcode
			FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
			WHERE Addresstype = 'UL'
		) UL on ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

	LEFT JOIN (SELECT 
			partnerprimaryorderid,
			SUM(QuantityOnboarded) QuantityOnboarded,
			SUM(Weight) Weight,
			SUM(Qbft) Qbft
			FROM tagnet_AppointmentSPN_PartnerFreightItems
			GROUP BY partnerprimaryorderid
		) pfi on pfi.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) maxdl
			FROM tagnet_AppointmentSPN_Orders
			WHERE jobtype  = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY PartnerPrimaryOrderID
		) dl on dl.partnerprimaryorderid = ord.partnerprimaryorderid

	LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob 
		FROM tagnet_AppointmentSPN_OrderMovementEvents ome
		JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID 
		--WHERE MovementCode = 'SetOnboardScan'
		GROUP BY PartnerPrimaryOrderID
		) onb on onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	/*OUTER APPLY (SELECT TOP 1 pon.partnerprimaryorderid, pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE notecode = 'Distance'
	AND ord.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
	) mi*/

	left join (select PartnerPrimaryOrderID, sum(FinalCuFt) FinalCuFt
	 FROM dbo.tagnet_Cubiscan_FreightDIMS oer
	 group by PartnerPrimaryOrderId
	 ) oer on oer.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Additional Labor') oacc

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Attempt') oacc2

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'DIM Reweigh') oacc3

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	 --AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Disposal') oacc4

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Transportation Surcharge') oacc6


	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Packaging') oacc7

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Mattress Disposal') oacc8

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Redelivery') oacc9

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Small Truck') oacc10

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Stairs') oacc11

	  outer apply (select sum(AccessorialRevenueAmount*AccessorialQty) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Storage') oacc12

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Time Stop') oacc13

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Time on site') oacc14

	 --packaging
	 --mattress disposal
	
	 --redelivery
	 --small truck
	 --Stairs
	 --Storage
	 --Time Stop 


	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode not in  ('Disposal', 'DIM Reweigh','Attempt','Additional Labor', 'Transportation', 'Transportation Surcharge', 'Packaging', 'Mattress Disposal', 'Redelivery', 'Small Truck', 'Stairs', 'Storage', 'Time Stop', 'Time on site')) oacc5

	
	--WHERE ord.PartnerPrimaryOrderID = '40U13279'

	--cubiscan registered column and billing column
	--Accessorials break them out 
	--Tableau Report

	GROUP BY 
        par.partnername,
        par.partnerid,
	cops.HIInvoiceNo,
	j2c.COPSControlNumber,
	ord.PartnerPrimaryOrderID,
	dl.maxdl,
	onb.minob,
	poh.DateAdded,
	poh.Reference1,
	poh.Reference2,
        cops.customernumber,
	ld.city,
	ld.state,
	ld.zipcode,
	ul.city,
	ul.state,
	ul.zipcode,
	pfi.QuantityOnboarded,
	pfi.Weight,
	oer.FinalCuFt,
	pfi.Qbft,
	Cops.HIInvoiceDate,
	Cops.Total
	--mi.Note

