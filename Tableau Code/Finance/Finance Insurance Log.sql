-- Custom SQL extracted from Tableau workbook: Finance Insurance Log
-- Project: Finance   Workbook ID: dd3e706e-61c3-4df9-a61a-0ec132fa5488
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: tagnet_AppointmentSPN_ShipmentInsuranceDetails (tagnet) | Custom SQL query: Consulta SQL personalizada =====
SELECT
[tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CertificateNumber] AS [CertificateNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CreatedDateUTC] AS [CreatedDateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[FragilePAKOverheadAmount] AS [FragilePAKOverheadAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[InsuranceQuotedAmount] AS [InsuranceQuotedAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[LastUpdateUTC] AS [LastUpdateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerID] AS [PartnerID],
  p.PartnerName,
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyLink] AS [PolicyLink],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyNumber] AS [PolicyNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyQRCode] AS [PolicyQRCode],
  ([FragilePAKOverheadAmount]+[InsuranceQuotedAmount])AS [ProviderFee],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentID] AS [ShipmentID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentValuation] AS [ShipmentValuation],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[Status] AS [Status],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[WaybillAdditional] AS [WaybillAdditional],
  max(cof.HIInvoiceNo) AS [InvoiceNumber],
  max(oa.AccessorialRevenueAmount) AS [Rate],
  max(o.ServiceLevel) as [ServiceLevel]
FROM [dbo].[tagnet_AppointmentSPN_ShipmentInsuranceDetails] [tagnet_AppointmentSPN_ShipmentInsuranceDetails]
left join [dbo].tagnet_AppointmentSPN_Partners p
on [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerID=p.PartnerID
left join tagnet_AppointmentSPN_Orders O
    on [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerPrimaryOrderID=o.PartnerPrimaryOrderID
    and [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerID=o.PartnerID
    and o.JobType='DELIVERY'
left join tagnet_AppointmentSPN_OrderAccessorials oa
	on o.JobRecID=oa.JobRecID
	and lower(oa.AccessorialCode) like '%insurance%'
left JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c
    on j2c.JobRecID = O.JobRecID
left JOIN tagnet_COPS_OrderFile cof
    on cof.CompanyNumber = j2c.COPSCompanyNumber
    AND cof.ControlNumber = j2c.COPSControlNumber
where CreateddateUTC >> <[Parameters].[Parámetro 1]> and 
cast (CreateddateUTC as date) <<= <[Parameters].[Parámetro 2]>
Group By [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CertificateNumber], 
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CreatedDateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[FragilePAKOverheadAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[InsuranceQuotedAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[LastUpdateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerID],
  p.PartnerName,
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyLink],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyQRCode],
  ([FragilePAKOverheadAmount]+[InsuranceQuotedAmount]),
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentValuation],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[Status],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[WaybillAdditional]

-- ===== [2] Data source: tagnet_AppointmentSPN_ShipmentInsuranceDetails (tagnet) | Custom SQL query: Consulta SQL personalizada =====
SELECT
[tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CertificateNumber] AS [CertificateNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CreatedDateUTC] AS [CreatedDateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[FragilePAKOverheadAmount] AS [FragilePAKOverheadAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[InsuranceQuotedAmount] AS [InsuranceQuotedAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[LastUpdateUTC] AS [LastUpdateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerID] AS [PartnerID],
  p.PartnerName,
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyLink] AS [PolicyLink],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyNumber] AS [PolicyNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyQRCode] AS [PolicyQRCode],
  ([FragilePAKOverheadAmount]+[InsuranceQuotedAmount])AS [ProviderFee],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentID] AS [ShipmentID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentValuation] AS [ShipmentValuation],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[Status] AS [Status],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[WaybillAdditional] AS [WaybillAdditional],
  max(cof.HIInvoiceNo) AS [InvoiceNumber],
  max(oa.AccessorialRevenueAmount) AS [Rate],
  max(o.ServiceLevel) as [ServiceLevel]
FROM [dbo].[tagnet_AppointmentSPN_ShipmentInsuranceDetails] [tagnet_AppointmentSPN_ShipmentInsuranceDetails]
left join [dbo].tagnet_AppointmentSPN_Partners p
on [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerID=p.PartnerID
left join tagnet_AppointmentSPN_Orders O
    on [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerPrimaryOrderID=o.PartnerPrimaryOrderID
    and [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerID=o.PartnerID
    and o.JobType='DELIVERY'
left join tagnet_AppointmentSPN_OrderAccessorials oa
	on o.JobRecID=oa.JobRecID
	and lower(oa.AccessorialCode) like '%insurance%'
left JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c
    on j2c.JobRecID = O.JobRecID
left JOIN tagnet_COPS_OrderFile cof
    on cof.CompanyNumber = j2c.COPSCompanyNumber
    AND cof.ControlNumber = j2c.COPSControlNumber
where CreateddateUTC >> <[Parameters].[Parámetro 1]> and 
cast (CreateddateUTC as date) <<= <[Parameters].[Parámetro 2]>
Group By [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CertificateNumber], 
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CreatedDateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[FragilePAKOverheadAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[InsuranceQuotedAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[LastUpdateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerID],
  p.PartnerName,
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyLink],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyQRCode],
  ([FragilePAKOverheadAmount]+[InsuranceQuotedAmount]),
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentValuation],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[Status],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[WaybillAdditional]

