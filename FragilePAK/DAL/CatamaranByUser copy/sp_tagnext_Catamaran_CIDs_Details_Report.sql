/* ===========================================================================
   sp_tagnext_Catamaran_CIDs_Details_Report
   Tableau source : Workbook "Catamaran By User" > sheet "CID's Details"
                    (view LUID 6df439fc-9176-465a-bc75-61b01866c95e)
   Datasource     : embedded "Custom SQL Query (tagnet)" (LUID ed3aad45-...)
   Grain          : CID (ConversationID) x UserName; SUM(Counts)
   No Tableau totals row on this sheet.
   =========================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_tagnext_Catamaran__By_User_CIDs_Details_Report
    @Begin_Date DATE,
    @End_Date   DATE,
    @CID        INT = NULL          -- optional drill-down to one conversation
AS
BEGIN
    SET NOCOUNT ON;

    IF @Begin_Date IS NULL OR @End_Date IS NULL
    BEGIN
        RAISERROR('@Begin_Date and @End_Date are required.', 16, 1);
        RETURN;
    END;

    ;WITH base AS
    (
        SELECT aa.UserEmail, aa.ConversationID, aa.Source, aa.Action, aa.Type,
               us.userFirstName + ' ' + us.userlastName AS UserName,
               COUNT(aa.Action) AS Counts
        FROM dbo.tagnet_CatamaranTMS_AuditLog aa
        LEFT JOIN dbo.tagnet_users us
               ON aa.UserEmail = us.EmailAddress
              AND us.userFirstName NOT LIKE '%admin%'
        WHERE CONVERT(datetime, CONVERT(datetimeoffset,
                  (aa.dateadded AT TIME ZONE 'UTC')) AT TIME ZONE 'Pacific Standard Time') >= @Begin_Date
          AND CAST(CONVERT(datetime, CONVERT(datetimeoffset,
                  (aa.dateadded AT TIME ZONE 'UTC')) AT TIME ZONE 'Pacific Standard Time') AS date) <= @End_Date
          AND aa.Source IS NOT NULL
          AND ISNULL(aa.UserEmail, '') <> ''
          AND aa.UserEmail NOT LIKE 'catamaran.messages%@fragilepak.com'
          AND aa.UserEmail NOT IN (SELECT GroupEmail FROM dbo.tagnet_CatamaranTMS_Group2Email)
          AND ((aa.Action = 'Create' AND aa.Type = 'Ticket Conversation')
            OR (aa.Action = 'Create' AND aa.Type = 'Ticket Side Conversation')
            OR (aa.Action = 'Insert' AND aa.Type = 'Message' AND aa.Source <> 'tagnet'))
          AND aa.Source <> 'emailBot'
          AND aa.UserEmail IN (SELECT EmailAddress FROM dbo.tagnet_Users
                                WHERE EmailAddress LIKE '%@agentgrid.net'
                                   OR EmailAddress LIKE '%@fragilepak.com'
                                   OR EmailAddress LIKE '%progisticsdistribution.com')
        GROUP BY aa.UserEmail, aa.Source, aa.Action, aa.Type,
                 us.userFirstName + ' ' + us.userlastName, aa.ConversationID
    )
    SELECT b.ConversationID AS CID, b.UserName, SUM(b.Counts) AS Counts
    FROM base b
    WHERE @CID IS NULL OR b.ConversationID = @CID
    GROUP BY b.ConversationID, b.UserName
    ORDER BY b.ConversationID, b.UserName;
END;
