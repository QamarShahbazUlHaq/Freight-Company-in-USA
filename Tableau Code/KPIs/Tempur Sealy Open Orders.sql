-- Custom SQL extracted from Tableau workbook: Tempur Sealy Open Orders
-- Project: KPIs   Workbook ID: 0f366213-8efd-4cca-99b7-f94b996ea539
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT top 100 percent
		
		[PICK_NUMBER]
      ,[ORDER_NUMBER]
      ,[HD_CARRIER]
      ,[HUB]
      ,[ZONE]
	  ,poh.PartnerPrimaryOrderID
	   , COALESCE(LatestOrder.ServiceProviderID, '') ServiceProviderID
	 , COALESCE(LatestOrder.StateName, '') StateName
	 , LatestZnNote.NoteDate RzNote
      ,[LEG2_SID]
      ,[Insert_Date]
      ,[LEG1_D1]
      ,[LEG2_X4]
      ,[LEG2_FIRSTAV]
      ,[LEG2_AG]
      ,[LEG2_AB]
      ,[LEG2_X6]
      ,[LEG2_X1]
      ,[LEG2_D1]
      ,[LEG2_A7]
      ,[LEG2_AV_COUNT]
      ,[ORIGIN_LOCATION]
      ,[LEG1_SID]
      ,[LEG1_CARRIER]
      ,[LEG2_INTERNAL_PLANNING_NOTES]
      ,[ACCOUNT]
      ,[DIVISION_ID]
      ,[Days_Aged]
	 
  FROM [tagnet].[dbo].[TPX_TRACKING] tpx

left JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh ON poh.PartnerID IN (735,
																					 737,
																					 739)
																   AND poh.Reference1 = tpx.LEG2_SID

OUTER APPLY (
					SELECT TOP 1 o.JobControlNumber, ors.StateName, o.ServiceProviderID
					FROM dbo.tagnet_AppointmentSPN_Orders o
						 LEFT JOIN dbo.tagnet_AppointmentSPN_OrderStates ors ON o.OrderState = ors.StateID
					WHERE o.PartnerID = poh.PartnerID
						  AND o.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
						  AND o.JobType = 'DELIVERY'
					ORDER BY o.CreatedDate DESC 
				) LatestOrder
	OUTER APPLY (
					SELECT TOP 1 orn.NoteDate
					FROM dbo.tagnet_AppointmentSPN_OrderNotes orn
					WHERE orn.PartnerID = poh.PartnerID
						  AND orn.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
						  AND orn.NoteCode = 'ZN'
					ORDER BY orn.NoteDate ASC  
				) LatestZnNote

order by tpx.Insert_Date asc

