-- Custom SQL extracted from Tableau workbook: Customer Invoice Report with SKUs
-- Project: Finance   Workbook ID: 9f3cb3ef-f2fb-46d9-aaf2-c2ba8535be45
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Invoice Report with SKUs | Custom SQL query: Custom SQL Query =====
SELECT 
        par.partnerid,
        par.partnername,
        cops.HIInvoiceNo InvoiceNo,
        j2c.COPSControlNumber ControlNumber,
        ord.PartnerPrimaryOrderID,
        poh.Reference1,
	    poh.Reference2,
        CAST(poh.DateAdded as date) DateAdded,
        CAST(onb.minob as date) [Onboard/FirstScan],
        CAST(dl.maxdl as date) POD,
        CAST(Cops.HIInvoiceDate as date) InvoiceDate,
        ord.PUName,
        ld.city [OR City],
	    ld.state [OR State],
	    ld.zipcode [OR Zip],
        ord.DLName,
        ul.city [DL City],
	    ul.state [DL State],
	    ul.zipcode [DL Zip],
zone.[Zone],
distance.distance,

        
       
	
  	ISNULL(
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
	) ServiceLevel,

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
	--isnull(oer.FinalCuFt, pfi.qbft) [Cubiscan],
	
	Cops.Total [Total] ,
	SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
	SUM(ISNULL(RevenueBaseRate,0)) Base, 
	SUM(ISNULL(RevenueBeyond,0)) Beyond,
    SUM(ISNULL(RevenueTechnology,0)) Other,
	SUM(ISNULL(RevenueFSC,0)) As FSC,
    SUM(ISNULL(oa.Transportation,0)) Transportation,
	SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,	
	STUFF((SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
WHERE sk.PartnerPrimaryOrderID = ord.partnerprimaryorderid
FOR xml PATH ('')), 1, 1, '') Skus
	
	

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
		
			AND CAST(HIInvoiceDate as date) >>= <[Parameters].[Parameter 1]>
			AND CAST(HIInvoiceDate as Date) <<= <[Parameters].[Parameter 2]>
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



	left join (select PartnerPrimaryOrderID, sum(FinalCuFt) FinalCuFt
	 FROM dbo.tagnet_Cubiscan_FreightDIMS oer
	 group by PartnerPrimaryOrderId
	 ) oer on oer.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

   OUTER APPLY(SELECT TOP 1 REPLACE(REPLACE(Note, 'mi', ''), ',', '') as Distance FROM
tagnet_AppointmentSPN_PartnerOrderNotes ordn
WHERE NoteCode = 'Distance' and ord.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID) distance

outer apply (SELECT  top 1 Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = ord.DLZipcode
AND GeoZ.Origin_Zipcode = ord.PUZipcode) zone
	
where ord.orderstate in (5)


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
            ord.PUName,
	ld.city,
	ld.state,
	ld.zipcode,
     ord.DLName,
	ul.city,
	ul.state,
	ul.zipcode,
    zone.[Zone],
    distance.distance,
  	pfi.QuantityOnboarded,
	pfi.Weight,
	oer.FinalCuFt,
	pfi.Qbft,
	Cops.HIInvoiceDate,
	Cops.Total

-- ===== [2] Data source: Invoice Report with SKUs | Custom SQL query: Custom SQL Query =====
SELECT 
        par.partnerid,
        par.partnername,
        cops.HIInvoiceNo InvoiceNo,
        j2c.COPSControlNumber ControlNumber,
        ord.PartnerPrimaryOrderID,
        poh.Reference1,
	    poh.Reference2,
        CAST(poh.DateAdded as date) DateAdded,
        CAST(onb.minob as date) [Onboard/FirstScan],
        CAST(dl.maxdl as date) POD,
        CAST(Cops.HIInvoiceDate as date) InvoiceDate,
        ord.PUName,
        ld.city [OR City],
	    ld.state [OR State],
	    ld.zipcode [OR Zip],
        ord.DLName,
        ul.city [DL City],
	    ul.state [DL State],
	    ul.zipcode [DL Zip],
zone.[Zone],
distance.distance,

        
       
	
  	ISNULL(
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
	) ServiceLevel,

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
	--isnull(oer.FinalCuFt, pfi.qbft) [Cubiscan],
	
	Cops.Total [Total] ,
	SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
	SUM(ISNULL(RevenueBaseRate,0)) Base, 
	SUM(ISNULL(RevenueBeyond,0)) Beyond,
    SUM(ISNULL(RevenueTechnology,0)) Other,
	SUM(ISNULL(RevenueFSC,0)) As FSC,
    SUM(ISNULL(oa.Transportation,0)) Transportation,
	SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,	
	STUFF((SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
WHERE sk.PartnerPrimaryOrderID = ord.partnerprimaryorderid
FOR xml PATH ('')), 1, 1, '') Skus
	
	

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
		
			AND CAST(HIInvoiceDate as date) >>= <[Parameters].[Parameter 1]>
			AND CAST(HIInvoiceDate as Date) <<= <[Parameters].[Parameter 2]>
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



	left join (select PartnerPrimaryOrderID, sum(FinalCuFt) FinalCuFt
	 FROM dbo.tagnet_Cubiscan_FreightDIMS oer
	 group by PartnerPrimaryOrderId
	 ) oer on oer.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

   OUTER APPLY(SELECT TOP 1 REPLACE(REPLACE(Note, 'mi', ''), ',', '') as Distance FROM
tagnet_AppointmentSPN_PartnerOrderNotes ordn
WHERE NoteCode = 'Distance' and ord.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID) distance

outer apply (SELECT  top 1 Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = ord.DLZipcode
AND GeoZ.Origin_Zipcode = ord.PUZipcode) zone
	
where ord.orderstate in (5)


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
            ord.PUName,
	ld.city,
	ld.state,
	ld.zipcode,
     ord.DLName,
	ul.city,
	ul.state,
	ul.zipcode,
    zone.[Zone],
    distance.distance,
  	pfi.QuantityOnboarded,
	pfi.Weight,
	oer.FinalCuFt,
	pfi.Qbft,
	Cops.HIInvoiceDate,
	Cops.Total

