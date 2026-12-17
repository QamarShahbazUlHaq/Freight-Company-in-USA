-- Custom SQL extracted from Tableau workbook: Volume By FC
-- Project: KPIs   Workbook ID: 5517006f-9154-4d6e-b0cc-daffad81a2e9
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
SELECT [JobControlNumber]
      ,del.[PartnerPrimaryOrderID]
      ,[MasterFC]
      ,[FC]
      ,[DriverUsername]
      ,[Route]
      ,[Zone]
      ,[PUZipcode]
      ,[DLZipcode]
      ,[EventDate]
      ,[POD]
      ,[ServiceLevel]
      ,[JobType]
      ,[OrderStatus]
      ,[eDemand]
      ,[OutForDeliveryScan]
      ,[DeliveryScan]
      ,[Items]
      ,[Wgt]
      ,[Cbft]
	  , ro.LoadCity
	  ,ro.UnLoadCity
	  ,ro.TotalMiles
  FROM [tagnet_reporting].[dbo].[analysis_deliveries] del
  join [tagnet_reporting].[dbo].[analysis_registeredorders] ro on del.PartnerPrimaryOrderID = ro.partnerprimaryorderid

  where --fc = 'AZ008'
   pod >>= <[Parameters].[Parameter 1]>
  and pod <<= <[Parameters].[Parameter 2]>

