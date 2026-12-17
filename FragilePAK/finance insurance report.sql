 
/*[tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CertificateNumber] AS [CertificateNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[CreatedDateUTC] AS [CreatedDateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[FragilePAKOverheadAmount] AS [FragilePAKOverheadAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[InsuranceQuotedAmount] AS [InsuranceQuotedAmount],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[InvoiceNumber] AS [InvoiceNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[LastUpdateUTC] AS [LastUpdateUTC],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerID] AS [PartnerID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID] AS [PartnerPrimaryOrderID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyLink] AS [PolicyLink],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyNumber] AS [PolicyNumber],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PolicyQRCode] AS [PolicyQRCode],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ProviderFee] AS [ProviderFee],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[Rate] AS [Rate],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentID] AS [ShipmentID],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[ShipmentValuation] AS [ShipmentValuation],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[Status] AS [Status],
  [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[WaybillAdditional] AS [WaybillAdditional]
*/
SELECT   [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID] ,
O.JobRecID,
cof.CompanyNumber,
cof.ControlNumber,
max(cof.HIINvoiceNo) as HIINvoiceNo,
max(o.CustomerInvoiceAmount) CustomerInvoiceAmount,
SUM(CASE WHEN AccessorialCode = 'Insurance' THEN AccessorialRevenueAmount ELSE 0 END) INS_Rev
FROM [dbo].[tagnet_AppointmentSPN_ShipmentInsuranceDetails] [tagnet_AppointmentSPN_ShipmentInsuranceDetails]
left join tagnet_AppointmentSPN_Orders O
    on [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerPrimaryOrderID=o.PartnerPrimaryOrderID
    and [tagnet_AppointmentSPN_ShipmentInsuranceDetails].PartnerID=o.PartnerID
    and o.JobType='DELIVERY'
left JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c
    on j2c.JobRecID = O.JobRecID
left JOIN tagnet_COPS_OrderFile cof
    on cof.CompanyNumber = j2c.COPSCompanyNumber
    AND cof.ControlNumber = j2c.COPSControlNumber
left join dbo.tagnet_AppointmentSPN_OrderAccessorials acc
	on o.JobRecID=acc.JobRecID
	and acc.AccessorialCode = 'Insurance'
where CreateddateUTC > '2025-06-01' 
and  CreateddateUTC <= '2025-06-05'
 --and [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID] = '737U2511349'
 group by [tagnet_AppointmentSPN_ShipmentInsuranceDetails].[PartnerPrimaryOrderID] ,
O.JobRecID,
cof.CompanyNumber,
cof.ControlNumber

 
 