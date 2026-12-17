-- Custom SQL extracted from Tableau workbook: MasterLoadID Report
-- Project: Finance   Workbook ID: 468e9137-89b8-42a1-b6c0-86981d0be097
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: analysis_masterloadids+ (tagnet_reporting) | Custom SQL query: Custom SQL Query =====
SELECT [analysis_masterloadids].[MasterLoadID] AS [MasterLoadID],
  [analysis_masterloadids].[Origin] AS [Origin],
  [analysis_masterloadids].[Destination] AS [Destination],
  [analysis_masterloadids].[Carrier] AS [Carrier],
  [analysis_masterloadids].[Type] AS [Type],
  [analysis_masterloadids].[CarrierName] AS [CarrierName],
  [analysis_masterloadids].[ServiceProviders] AS [ServiceProviders],
  [analysis_masterloadids].[Orders] AS [Orders],
  [analysis_masterloadids].[LoadCost] AS [LoadCost],
  [analysis_masterloadids].[BilledCost] AS [BilledCost],
  [analysis_masterloadids].[CBFT] AS [CBFT],
  [analysis_masterloadids].[OnboardedItems] AS [OnboardedItems],
  [analysis_masterloadids].[ActWeight] AS [ActWeight],
  [analysis_masterloadids].[BillableWeight] AS [BillableWeight],
  [analysis_masterloadids].[EstLoad] AS [EstLoad],
  [analysis_masterloadids].[ActLoad] AS [ActLoad],
  [analysis_masterloadids].[EstUnload] AS [EstUnload],
  [analysis_masterloadids].[ActualUnloadDate] AS [ActualUnloadDate],
  [analysis_masterloadids].[CreatedOn] AS [CreatedOn],
  [analysis_masterloadids].[AddedToTable] AS [AddedToTable],
  [analysis_masterloadids].[Modified] AS [Modified],
  [analysis_masterloadids].[Distance] AS [Distance],
  [XdOrigin].[CrossdockCode] AS [CrossdockCode],
  [XdOrigin].[Market] AS [Market],
  [XdOrigin].[City] AS [City],
  [XdOrigin].[State] AS [State],
  [XdOrigin].[Zipcode] AS [Zipcode],
  [XdOrigin].[DoesDelivery] AS [DoesDelivery],
  [XdOrigin].[IsInternal] AS [IsInternal],
  [XdOrigin].[IsActive] AS [IsActive],
  [XdDestination].[CrossdockCode] AS [CrossdockCode (analysis_crossdocks)],
  [XdDestination].[Market] AS [Market (analysis_crossdocks)],
  [XdDestination].[City] AS [City (analysis_crossdocks)],
  [XdDestination].[State] AS [State (analysis_crossdocks)],
  [XdDestination].[Zipcode] AS [Zipcode (analysis_crossdocks)],
  [XdDestination].[DoesDelivery] AS [DoesDelivery (analysis_crossdocks)],
  [XdDestination].[IsInternal] AS [IsInternal (analysis_crossdocks)],
  [XdDestination].[IsActive] AS [IsActive (analysis_crossdocks)]
FROM [dbo].[analysis_masterloadids] [analysis_masterloadids]
LEFT JOIN [dbo].[analysis_crossdocks] [XdOrigin] ON (TRIM([analysis_masterloadids].[Origin]) = [XdOrigin].[CrossdockCode])
  LEFT JOIN [dbo].[analysis_crossdocks] [XdDestination] ON (TRIM([analysis_masterloadids].[Destination]) = [XdDestination].[CrossdockCode])

