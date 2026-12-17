/*================================================================================================
  Register "Massood Open Orders with Quoted Amount" in the T25 report scheduler
  - report definition  -> dbo.t25_Reports
  - daily schedule     -> dbo.t25_ReportSchedules (via dbo.sp_t25_CreateReportSchedule)

  Run AFTER dbo.sp_t25_OpenOrders_WithQuotedAmount_Report has been created.
  Re-runnable: skips the insert if a report / schedule with the same name already exists.

  Schedule: daily, CSV, 07:00 (scheduler local time = US Central, same convention as the other
  daily schedules, e.g. 08:00 -> NextRunAt 14:00 UTC). First run: 2026-11-19 07:00 CST = 13:00 UTC.
================================================================================================*/
SET NOCOUNT ON;

DECLARE @ReportName   NVARCHAR(200) = N'Open Orders with Quoted Amount';
DECLARE @ScheduleName NVARCHAR(100) = N'Massood Logistics (1434) - Daily Open Orders with Quoted Amount';
DECLARE @Recipients   NVARCHAR(MAX) = N'["user_a98628@example.com"]';
DECLARE @Username     NVARCHAR(50)  = N'qamar';   -- change to your T25 username if different
DECLARE @ReportID     UNIQUEIDENTIFIER;

-------------------------------------------------------------------------------------------------
-- 1) Report definition
-------------------------------------------------------------------------------------------------
SELECT @ReportID = ReportID FROM dbo.t25_Reports WHERE Name = @ReportName;

IF @ReportID IS NULL
BEGIN
    SET @ReportID = NEWID();

    INSERT INTO dbo.t25_Reports (ReportID, Name, Description, Query, Parameters, CreatedBy, UpdatedBy, IsActive, IsFavorite)
    VALUES (
        @ReportID,
        @ReportName,
        N'Open orders for one partner (same open-order logic as tagnet_AppointmentSPN_TrackingReport) with the quoted Transportation, Last Mile, Fuel Surcharge, Valuation and Total Quoted Amount from tagnet_RAQ_QuotingLog.',
        N'EXEC dbo.sp_t25_OpenOrders_WithQuotedAmount_Report @partnerId',
        N'[{"name":"partnerId","type":"string","required":true,"description":"Partner ID"}]',
        @Username, @Username, 1, 0
    );
    PRINT 'Report definition created: ' + CAST(@ReportID AS VARCHAR(36));
END
ELSE
    PRINT 'Report definition already exists: ' + CAST(@ReportID AS VARCHAR(36));

-------------------------------------------------------------------------------------------------
-- 2) Daily schedule for Massood
-------------------------------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.t25_ReportSchedules WHERE Name = @ScheduleName)
BEGIN
    EXEC dbo.sp_t25_CreateReportSchedule
        @ReportID   = @ReportID,
        @Name       = @ScheduleName,
        @Frequency  = N'daily',
        @Time       = '07:00',
        @Format     = N'csv',
        @Recipients = @Recipients,
        @StartDate  = '2026-11-19T13:00:00',
        @Parameters = N'{"partnerId":"1434"}',
        @NextRunAt  = '2026-11-19T13:00:00',
        @Username   = @Username;
END
ELSE
    PRINT 'Schedule already exists - not changed.';
GO

-- Check
SELECT r.Name AS ReportName, r.Query, s.Name AS ScheduleName, s.Frequency, s.Time, s.Format,
       s.Recipients, s.Parameters, s.Status, s.NextRunAt
FROM dbo.t25_ReportSchedules s
JOIN dbo.t25_Reports r ON r.ReportID = s.ReportID
WHERE s.Name = N'Massood Logistics (1434) - Daily Open Orders with Quoted Amount';
GO

/*-- Rollback
DELETE s FROM dbo.t25_ReportSchedules s WHERE s.Name = N'Massood Logistics (1434) - Daily Open Orders with Quoted Amount';
DELETE r FROM dbo.t25_Reports r WHERE r.Name = N'Open Orders with Quoted Amount'
    AND NOT EXISTS (SELECT 1 FROM dbo.t25_ReportSchedules s WHERE s.ReportID = r.ReportID);
DROP PROCEDURE IF EXISTS dbo.sp_t25_OpenOrders_WithQuotedAmount_Report;
*/
