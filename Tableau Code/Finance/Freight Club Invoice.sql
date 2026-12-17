-- Custom SQL extracted from Tableau workbook: Freight Club Invoice
-- Project: Finance   Workbook ID: 8f4b979f-c509-4eca-948e-7d96c6233322
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 
	cops.HIInvoiceNo InvoiceNo,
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
	oer.total [Cubiscan Expected Revenue],
	oar.total [Cubiscan Actual Revenue],
	
	Cops.Total [COPS Total] ,
	--SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
	SUM(ISNULL(RevenueBaseRate,0)) Base, 
	SUM(ISNULL(RevenueBeyond,0)) Beyond,
	SUM(ISNULL(RevenueTechnology,0)) Other,
	SUM(ISNULL(RevenueFSC,0)) As FSC,
	
	
	sum(isnull(RevenueAddOns,0)) AddOns,
	
	SUM(ISNULL(oa.Transportation,0)) Transportation,
	SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,
	
	sum(isnull(oacc2.aca,0)) Attempt,
	sum(isnull(oacc3.aca,0)) DimReweigh,
	sum(isnull(oacc4.aca,0)) Disposal,
	sum(isnull(oacc6.aca,0)) TransportationSurcharge,
	sum(isnull(oacc.aca,0)) AdditonalLabor,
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
			HIInvoiceDate,
			HIInvoiceNo,
			RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11 Total
			FROM dbo.tagnet_COPS_OrderFile
			WHERE StatusCode = 'H'
			AND (RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11) != 0
			AND CustomerNumber = 30007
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

	left join (select PartnerPrimaryOrderID, base+beyond+transportation+FSC+Accessorials as Total
	 FROM tagnet_SPNQuoting_OrderExpectedRevenueLog oer
	 ) oer on oer.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	 left join (select PartnerPrimaryOrderID, base+beyond+transportation+FSC+Accessorials as Total
	  FROM tagnet_SPNQuoting_OrderCubiscanRevenueLog oar
	 ) oar on oar.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID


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
	 AND ord.jobtype = 'Delivery'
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
	 and AccessorialCode not in  ('Disposal', 'DIM Reweigh','Attempt','Additional Labor', 'Transportation', 'Transportation Surcharge' )) oacc5

	
	--WHERE ord.PartnerPrimaryOrderID = '40U13279'

	--cubiscan registered column and billing column
	--Accessorials break them out 
	--Tableau Report

	GROUP BY 
	cops.HIInvoiceNo,
	j2c.COPSControlNumber,
	ord.PartnerPrimaryOrderID,
	dl.maxdl,
	onb.minob,
	poh.DateAdded,
	poh.Reference1,
	poh.Reference2,
	ld.city,
	ld.state,
	ld.zipcode,
	ul.city,
	ul.state,
	ul.zipcode,
	pfi.QuantityOnboarded,
	pfi.Weight,
	oer.total,
	oar.total,
	pfi.Qbft,
	Cops.HIInvoiceDate,
	Cops.Total
	--mi.Note

