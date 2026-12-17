/*================================================================================================
  Procedure   : dbo.sp_t25_OpenOrders_WithQuotedAmount_Report
  Author      : Qamar
  Create date : 2026-11-18
  Description : Open orders for a partner (Massood Logistics = 1434) with their quoted amounts.
                Emailed daily as CSV via the T25 report scheduler.

  Open order  = DELIVERY/PICKUP job, not completed/canceled, not yet billed, registered in the
                last 18 months (same filters as tagnet_AppointmentSPN_TrackingReport).
  Quoted Amount = Transportation + Base + Beyond + FSC + Insurance from tagnet_RAQ_QuotingLog
                (matches the quote returned to the partner).
================================================================================================*/
CREATE OR ALTER PROCEDURE dbo.sp_t25_OpenOrders_WithQuotedAmount_Report
    @partnerId VARCHAR(10) = '1434'
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
         h.DateAdded             AS [Registration Date]
        ,h.Reference1            AS [Sales Order]
        ,h.Reference2            AS [PO Number]
        ,h.PartnerPrimaryOrderID AS [Tracking Number]
        ,o.JobType               AS [Job Type]
        ,o.ServiceLevel          AS [Service Level]
        ,o.OrderStatus           AS [Status]
        ,o.DLName                AS [Consignee Name]
        ,o.DLCity                AS [Consignee City]
        ,o.DLState               AS [Consignee State]
        ,h.QuoteID               AS [Quote ID]
        ,q.Transportation        AS [Quoted Transportation]
        ,q.Base + q.Beyond       AS [Quoted Last Mile]
        ,q.FSC                   AS [Quoted Fuel Surcharge]
        ,q.Transportation + q.Base + q.Beyond + q.FSC + ISNULL(q.Insurance, 0) AS [Quoted Amount]
    FROM dbo.tagnet_AppointmentSPN_PartnerOrderHeaders h WITH (NOLOCK)
    JOIN dbo.tagnet_AppointmentSPN_Orders o WITH (NOLOCK)
        ON o.PartnerID = h.PartnerID
       AND o.PartnerPrimaryOrderID = h.PartnerPrimaryOrderID
    OUTER APPLY (
        SELECT TOP (1) ql.Transportation, ql.Base, ql.Beyond, ql.FSC, ql.Insurance
        FROM dbo.tagnet_RAQ_QuotingLog ql WITH (NOLOCK)
        WHERE ql.P_QuoteID = h.QuoteID
        ORDER BY ql.Id DESC
    ) q
    WHERE h.PartnerID = TRY_CAST(@partnerId AS INT)
      AND h.DateAdded >= DATEADD(MONTH, -18, GETDATE())
      AND o.JobType IN ('DELIVERY', 'PICKUP')
      AND o.OrderState NOT IN (5, 7, 9, 10, 13, 16, 26, 50, 54, 73, 82)
      AND ISNULL(o.BillingStatusCode, '') = ''
    ORDER BY h.DateAdded;
END
GO
