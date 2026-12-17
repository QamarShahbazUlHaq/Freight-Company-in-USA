-- Custom SQL extracted from Tableau workbook: 14 Day Order Created Report
-- Project: KPIs   Workbook ID: 58874bf4-b0fb-46c7-98aa-a940255d4a88
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT orders.PartnerPrimaryOrderID AS [PRO Number],
       orders.PartnerID,
       partners.PartnerName,

       --orders.DLActualArrive, 
       poh.DateAdded,
       onbscan.MovementDate [First Scan],
       ome.[MovementDate] [Last Scan],
       ome.[MovementFacilityId] [Last Scan Location],
       ostat.OrderStatus [Order Status],
       'N' [Invoice?],



       --LastDL.orderstatus [Current State], 

       (
           SELECT MAX(dr.EventDate)
           FROM dbo.tagnet_AppointmentSPN_Orders o
		        JOIN dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr ON jr.JobRecID = o.JobRecID
				JOIN dbo.tagnet_AppointmentDispatchSPN_DailyResources dr ON dr.ResourceID = jr.ResourceID
           WHERE 1=1
				 AND o.PartnerID = orders.PartnerID
                 AND o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
       ) [Scheduled Delivery Date],
       MAX(orders.ServiceProviderID) AS [Destination FC],
       poh.ShipperName [Origin Name],
       LD.Zipcode [Origin Zip],

       --lastdl.dlName as [Dest Name],


       UL.Zipcode [Dest Zip],
       pfi.QuantityOnboarded AS [Pieces],
       pfi.Weight Weight,
       code.NoteCode,
       DATEDIFF(d, MAX(ome.MovementDate), GETDATE()) AS [Number of Days]
--onbscan.rn

--row_number() over (partition by orders.partnerprimaryorderID order by onbscan.onb)  as rn

FROM dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh
    INNER JOIN dbo.tagnet_AppointmentSPN_Orders AS orders ON poh.PartnerID = orders.PartnerID
														  AND poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
    INNER JOIN dbo.tagnet_AppointmentSPN_Partners partners ON partners.PartnerID = poh.PartnerID

    -- LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh2 on poh.PartnerprimaryorderID = orders.PartnerPrimaryOrderID


    OUTER APPLY
(
    SELECT TOP 1
           AddressType,
           Name,
           City,
           State,
           Zipcode
    FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
    WHERE poh.PartnerID = LD.PartnerID
          AND poh.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
          AND AddressType = 'LD'
) LD
    OUTER APPLY
(
    SELECT TOP 1
           nc.NoteCode
    FROM dbo.tagnet_AppointmentSPN_OrderNotes nc
    WHERE nc.PartnerID = poh.PartnerID
          AND nc.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
          AND nc.NoteCode = 'CF'
) code
    OUTER APPLY
(
    SELECT TOP 1
           AddressType,
           Name,
           City,
           State,
           Zipcode
    FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
    WHERE poh.PartnerID = UL.PartnerID
          AND poh.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
          AND AddressType = 'UL'
) UL
    OUTER APPLY
    (
        SELECT PartnerPrimaryOrderID,
               SUM(QuantityOnboarded) QuantityOnboarded,
               SUM(Weight) Weight,
               SUM(Qbft) Qbft,
               PartnerID
        FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems fi
		WHERE poh.PartnerID = fi.PartnerID
              AND poh.PartnerPrimaryOrderID = fi.PartnerPrimaryOrderID
        GROUP BY PartnerPrimaryOrderID,
                 PartnerID
    ) pfi
    OUTER APPLY
(
    SELECT TOP 1
           ome.*
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents_Reporting ome
    WHERE poh.PartnerID = ome.PartnerID
          AND poh.PartnerPrimaryOrderID = ome.PartnerPrimaryOrderID
          AND MovementFacilityId NOT IN ( 'ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043',
                                          'CO007', 'LVSAC', 'NC011', 'NJ008', 'SCDCH', 'SCDCO', 'SCDDP', 'SCDDV',
                                          'SCDPT'
                                        )
          -- AND ome.MovementDate >> @Cutoff
          AND ome.MovementCode IN ( 'SetOnboardScan', 'SetTruckLoad', 'SetTruckUnload', 'OutForDelivery', 'DELIVERED',
                                    'Inventory'
                                  )
    --    and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

    ORDER BY ome.MovementDate ASC
) onbscan
    OUTER APPLY
(
    SELECT TOP 1
           ome.*
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents_Reporting ome
    WHERE poh.PartnerID = ome.PartnerID
          AND poh.PartnerPrimaryOrderID = ome.PartnerPrimaryOrderID
          AND MovementFacilityId NOT IN ( 'ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043',
                                          'CO007', 'LVSAC', 'NC011', 'NJ008', 'SCDCH', 'SCDCO', 'SCDDP', 'SCDDV',
                                          'SCDPT'
                                        )
          -- AND ome.MovementDate >> @Cutoff
          AND ome.MovementCode IN ( 'SetOnboardScan', 'SetTruckLoad', 'SetTruckUnload', 'OutForDelivery', 'DELIVERED',
                                    'Inventory'
                                  )
    --    and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

    ORDER BY ome.MovementDate DESC
) ome


    --outer apply(select case when z.orderstatus in ('Disposition Needed' 

    /*LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
    FROM dbo.tagnet_appointmentSPN_Orders
    WHERE Jobtype = 'delivery'
    AND Orderstatus !='Canceled/Ignore'
    AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
    GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
    ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID*/

    OUTER APPLY
(
    SELECT TOP 1
           OrderStatus
    FROM dbo.tagnet_AppointmentSPN_Orders z
    WHERE z.PartnerID = poh.PartnerID
          AND z.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
          AND z.JobType = 'Delivery'
          AND z.OrderState NOT IN ( 110, 109, 122, 10, 114, 116, 117, 68, 69, 115, 16, 70, 26, 9, 121, 49, 89, 5, 3,
                                    22, 7, 60, 51, 67, 62, 13, 82, 39, 37, 58, 38, 61, 99, 87, 66, 11, 79, 12, 53, 80,
                                    107, 54, 28, 112, 56, 32, 34, 15, 120, 36, 86, 6, 119, 50, 73, 8, 83, 88, 35, 33,
                                    72, 44, 45, 47, 55, 102
                                  )
    ORDER BY z.LastUpdate DESC
) ostat

--where poh.partnerID = @ParID
--where orders.PartnerPrimaryOrderID = '902430013X'
--and ostat.orderstatus is not null
WHERE orders.OrderState NOT IN ( 106, 110, 109, 122, 10, 114, 116, 117, 68, 69, 115, 16, 70, 26, 9, 121, 49, 89, 5, 3,
                                 22, 7, 60, 51, 67, 62, 13, 82, 39, 37, 58, 38, 61, 99, 87, 66, 11, 79, 12, 53, 80,
                                 107, 54, 28, 112, 56, 32, 34, 15, 120, 36, 86, 6, 119, 50, 73, 8, 83, 88, 35, 33, 72,
                                 44, 45, 47, 55, 102
                               )
      AND orders.JobType IN ( 'Delivery' )
      AND poh.PartnerID NOT IN ( 999 )
      --and orders.OrderState NOT IN('82','10','50')
      AND CAST(ome.MovementDate AS DATE) <<= DATEADD(d, -14, CAST(GETDATE() AS DATE))
      --and ConfirmedDL.lastdl is null
      AND orders.DLActualArrive IS NULL
      AND (orders.ServiceProviderID NOT IN
           (
               SELECT ServiceProviderID
               FROM tagnet_AppointmentSPN_ServiceProviders
               WHERE ISNULL(MasterSPCode, '') <<>> ''
           )
          )
      AND
      (
          orders.BillingStatusCode NOT IN ('I')
          OR orders.BillingStatusCode IS NULL
      )
      AND orders.ServiceProviderID NOT IN ( 'TXLIQ', 'TX043', 'ABYTX', 'NH005', 'NJ015', 'NJ008', 'DDDC', 'PALIQ',
                                            'ABYPA', 'ABYIN', 'INLIQ', 'IL012', 'MO013', 'OH019', 'GALIQ', 'ABYCA',
                                            'CA054', 'CALIQ', 'ARHAUS', 'ARHUS', 'ENLAB'
                                          )

      -- and orders.PartnerID != '437'

      AND poh.PartnerPrimaryOrderID NOT IN
          (
              SELECT pfi.PartnerPrimaryOrderID
              FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
              WHERE PartnerID IN ( 304, 453 )
                    AND [Description] = 'Pending file'
          )
--and orders.PartnerPrimaryOrderID = '213U63609'
--and orders.BillingStatusCode is not null
--or orders.serviceproviderID = 'MO013')
--and orders.BillingStatusCode is null
--and orders.PartnerPrimaryOrderID = '185u215963'


--and orders.ServiceProviderID = 'MO013'

--and onbscan.rn = 1

--and orders.ServiceProviderID not in ('%500', '%200')

GROUP BY orders.PartnerPrimaryOrderID,
         orders.PartnerID,
         --orders.orderstatus, 
         --orders.JobRecID,
         partners.PartnerName,
         code.NoteCode,
         LD.City,
         LD.State,
         LD.Zipcode,
         --lastdl.dlName,
         UL.City,
         UL.State,
         UL.Zipcode,
         pfi.QuantityOnboarded,
         pfi.Weight,
         poh.ShipperName,
         poh.DateAdded,
         ome.MovementFacilityId,
         onbscan.MovementDate,
         ome.MovementDate,
         --orders.BillingStatusCode,
         --ConfirmedDL.lastdl,
         orders.ServiceProviderID,
         ostat.OrderStatus,
         pfi.PartnerID
--lastdl.OrderStatus




UNION ALL
SELECT orders.PartnerPrimaryOrderID AS [PRO Number],
       orders.PartnerID,
       partners.PartnerName,

       --orders.DLActualArrive, 
       poh.DateAdded,
       onbscan.MovementDate [First Scan],
       ome.[MovementDate] [Last Scan],
       ome.[MovementFacilityId] [Last Scan Location],
       ostat.OrderStatus [Order Status],
       CASE
           WHEN orders.BillingStatusCode = 'I' THEN
               'Y'
           ELSE
               'N'
       END [Invoice?],


       --LastDL.orderstatus [Current State], 

       (
           SELECT MAX(dr.EventDate)
           FROM dbo.tagnet_AppointmentSPN_Orders o
		        JOIN dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr ON jr.JobRecID = o.JobRecID
				JOIN dbo.tagnet_AppointmentDispatchSPN_DailyResources dr ON dr.ResourceID = jr.ResourceID
           WHERE 1=1
				 AND o.PartnerID = orders.PartnerID
                 AND o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
       ) [Scheduled Delivery Date],
       MAX(orders.ServiceProviderID) AS [Destination FC],
       poh.ShipperName [Origin Name],
       LD.Zipcode [Origin Zip],

       --lastdl.dlName as [Dest Name],


       UL.Zipcode [Dest Zip],
       pfi.QuantityOnboarded AS [Pieces],
       pfi.Weight Weight,
       code.NoteCode,
       DATEDIFF(d, MAX(ome.MovementDate), GETDATE()) AS [Number of Days]
--onbscan.rn

--row_number() over (partition by orders.partnerprimaryorderID order by onbscan.onb)  as rn
FROM dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh
    INNER JOIN dbo.tagnet_AppointmentSPN_Orders AS orders ON poh.PartnerID = orders.PartnerID
														  AND poh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
    LEFT JOIN dbo.tagnet_AppointmentSPN_Partners partners ON partners.PartnerID = poh.PartnerID
    OUTER APPLY
(
    SELECT TOP 1
           AddressType,
           Name,
           City,
           State,
           Zipcode
    FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
    WHERE 1=1
		AND poh.PartnerID = LD.PartnerID
		AND poh.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
		AND AddressType = 'LD'
          
) LD
    OUTER APPLY
(
    SELECT TOP 1
           AddressType,
           Name,
           City,
           State,
           Zipcode
    FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
    WHERE poh.PartnerID = UL.PartnerID
          AND poh.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
          AND AddressType = 'UL'
) UL
    OUTER APPLY
    (
        SELECT PartnerPrimaryOrderID,
               SUM(QuantityOnboarded) QuantityOnboarded,
               SUM(Weight) Weight,
               SUM(Qbft) Qbft,
               PartnerID
        FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems fi
		WHERE poh.PartnerID = fi.PartnerID
              AND poh.PartnerPrimaryOrderID = fi.PartnerPrimaryOrderID
        GROUP BY PartnerPrimaryOrderID,
                 PartnerID
    ) pfi
    OUTER APPLY
(
    SELECT TOP 1
           nc.NoteCode
    FROM dbo.tagnet_AppointmentSPN_OrderNotes nc
    WHERE poh.PartnerID = nc.PartnerID
          AND poh.PartnerPrimaryOrderID = nc.PartnerPrimaryOrderID
          AND nc.NoteCode = 'CF'
) code
    OUTER APPLY
(
    SELECT TOP 1
           ome.*
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents_Reporting ome
    -- JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
    WHERE poh.PartnerID = ome.PartnerID
          AND poh.PartnerPrimaryOrderID = ome.PartnerPrimaryOrderID
          AND MovementFacilityId NOT IN ( 'ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043',
                                          'CO007', 'LVSAC', 'NC011', 'NJ008', 'SCDCH', 'SCDCO', 'SCDDP', 'SCDDV',
                                          'SCDPT'
                                        )
          -- AND ome.MovementDate >> @Cutoff
          AND ome.MovementCode IN ( 'SetOnboardScan', 'SetTruckLoad', 'SetTruckUnload', 'OutForDelivery', 'DELIVERED',
                                    'Inventory'
                                  )
    ORDER BY ome.MovementDate ASC
) onbscan
    OUTER APPLY
(
    SELECT TOP 1
           ome.*
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents_Reporting ome
    WHERE poh.PartnerID = ome.PartnerID
          AND poh.PartnerPrimaryOrderID = ome.PartnerPrimaryOrderID
          AND MovementFacilityId NOT IN ( 'ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043',
                                          'CO007', 'LVSAC', 'NC011', 'NJ008', 'SCDCH', 'SCDCO', 'SCDDP', 'SCDDV',
                                          'SCDPT'
                                        )
          -- AND ome.MovementDate >> @Cutoff
          AND ome.MovementCode IN ( 'SetOnboardScan', 'SetTruckLoad', 'SetTruckUnload', 'OutForDelivery', 'DELIVERED',
                                    'Inventory'
                                  )
    ORDER BY ome.MovementDate DESC
) ome


    --outer apply(select case when z.orderstatus in ('Disposition Needed' 

    /*LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
    FROM dbo.tagnet_appointmentSPN_Orders
    WHERE Jobtype = 'delivery'
    AND Orderstatus !='Canceled/Ignore'
    AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
    GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
    ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID*/

    OUTER APPLY
(
    SELECT TOP 1
           OrderStatus
    FROM dbo.tagnet_AppointmentSPN_Orders z
    WHERE poh.PartnerID = z.PartnerID
          AND poh.PartnerPrimaryOrderID = z.PartnerPrimaryOrderID
          AND z.JobType = 'Delivery'
          AND z.OrderState = 1
    ORDER BY z.LastUpdate DESC
) ostat

--where poh.partnerID = @ParID
--where orders.PartnerPrimaryOrderID = '902430013X'
--and ostat.orderstatus is not null
WHERE orders.OrderState = 1

      --and orders.JobType in ('Delivery')
      --and orders.OrderState NOT IN('82','10','50')
      AND orders.PartnerID NOT IN ( 999 )
      AND CAST(ome.MovementDate AS DATE) <<= DATEADD(d, -14, CAST(GETDATE() AS DATE))
      --and ConfirmedDL.lastdl is null
      AND orders.DLActualArrive IS NULL
      AND (orders.ServiceProviderID NOT IN
           (
               SELECT ServiceProviderID
               FROM tagnet_AppointmentSPN_ServiceProviders
               WHERE ISNULL(MasterSPCode, '') <<>> ''
           )
          )

      --and ( orders.BillingStatusCode != 'I' or orders.BillingStatusCode is null)
      --and orders.BillingStatusCode is not null
      --or orders.serviceproviderID = 'MO013')
      --and orders.BillingStatusCode is null
      --and orders.PartnerPrimaryOrderID = '185u215963'

      AND ostat.OrderStatus != NULL
      AND orders.ServiceProviderID NOT IN ( 'TXLIQ', 'TX043', 'ABYTX', 'NH005', 'NJ015', 'NJ008', 'DDDC', 'PALIQ',
                                            'ABYPA', 'ABYIN', 'INLIQ', 'IL012', 'MO013', 'OH019', 'GALIQ', 'ABYCA',
                                            'CA054', 'CALIQ', 'ARHAUS', 'ARHUS', 'ENLAB'
                                          )

      --and orders.PartnerPrimaryOrderID = '213U63609'
      -- and orders.PartnerID != '437'

      AND poh.PartnerPrimaryOrderID NOT IN
          (
              SELECT pfi.PartnerPrimaryOrderID
              FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi
              WHERE 1=1
					AND PartnerID IN ( 304, 453 )
					AND [Description] = 'Pending file'
                    
          )


--and orders.ServiceProviderID = 'MO013'

--and onbscan.rn = 1

--and orders.ServiceProviderID not in ('%500', '%200')

GROUP BY orders.PartnerPrimaryOrderID,
         orders.PartnerID,
         --orders.orderstatus, 
         --orders.JobRecID,
         partners.PartnerName,
         LD.City,
         LD.State,
         LD.Zipcode,
         --lastdl.dlName,
         UL.City,
         UL.State,
         UL.Zipcode,
         pfi.QuantityOnboarded,
         pfi.Weight,
         poh.ShipperName,
         poh.DateAdded,
         onbscan.MovementDate,
         ome.MovementDate,
         orders.BillingStatusCode,
         ome.MovementFacilityId,
         --ConfirmedDL.lastdl,
         orders.ServiceProviderID,
         ostat.OrderStatus,
         code.NoteCode,
         pfi.PartnerID
--lastdl.OrderStatus

