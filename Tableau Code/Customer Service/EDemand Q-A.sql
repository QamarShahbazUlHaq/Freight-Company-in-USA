-- Custom SQL extracted from Tableau workbook: EDemand Q/A
-- Project: Customer Service   Workbook ID: de97a240-318c-4b36-bcd8-a726e52113fd
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT
      par.[PartnerID],
      par.PartnerName
      ,[PartnerPrimaryOrderID]
      ,[DLActualArrive]
      ,[OrderStatus]
      ,[JobType]
      ,[ServiceProviderID]
      ,sur.QuestionNumber
      ,sur.Question
      ,sur.Answer
  FROM [tagnet].[dbo].[tagnet_AppointmentSPN_Orders] ord

  inner join  dbo.tagnet_AppointmentSPN_eDEMANDSurveys sur on sur.JobRecID = ord.JobRecID
    join dbo.tagnet_AppointmentSPN_Partners par on par.PartnerID = ord.PartnerID
  where JobType = 'Delivery'

