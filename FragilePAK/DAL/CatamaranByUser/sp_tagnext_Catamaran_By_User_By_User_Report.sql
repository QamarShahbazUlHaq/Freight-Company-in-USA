/* ===========================================================================
   sp_tagnext_Catamaran_By_User_By_User_Report
   Tableau source : Workbook "Catamaran By User" > sheet "Catamaran Data"
                    (dashboard "Catamaran by User", view LUID 45bab3fc-...)
                    views/CatamaranByUser/sheets/CatamaranData
   Datasource     : embedded "Custom SQL Query (tagnet)"
                    (LUID ed3aad45-509b-422d-837e-5794bf6d668f)

   Shape          : same crosstab as the sheet - one row per user, measures
                    pivoted by Action and Source, plus Grand Total.

   Filters        : the sheet exposes Action / Source / Type / UserName
                    dropdowns, all set to (All). Action, Source and UserName
                    are reproduced as nullable parameters; NULL = (All).

   Note           : with every filter NULL this returns exactly the same rows
                    as sp_tagnext_Catamaran_By_User_By_User_Report - the two Tableau
                    sheets render the same query. They are kept as separate
                    procedures so either view can diverge later without
                    affecting the other.
   =========================================================================== */
ALTER PROCEDURE dbo.sp_tagnext_Catamaran_By_User_By_User_Report
    @Begin_Date DATE,
    @End_Date   DATE,
    @Action     VARCHAR(20)  = NULL,   -- NULL = (All); 'Created CIDs' or 'Emails'
    @Source     VARCHAR(50)  = NULL,   -- NULL = (All); e.g. 'tagnet', 'CatamaranApp'
    @UserName   NVARCHAR(100) = NULL,  -- NULL = (All); user display name
    @Inbox      NVARCHAR(MAX) = NULL,  -- comma-separated inbox names
    @Team       NVARCHAR(MAX) = NULL   -- comma-separated team names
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
        SELECT aa.UserEmail,
               aa.ConversationID,
               aa.Source,
               aa.Action,
               aa.Type,
               us.userFirstName + ' ' + us.userLastName AS UserName,
               COUNT(aa.Action) AS Counts
        FROM dbo.tagnet_CatamaranTMS_AuditLog aa
        LEFT JOIN dbo.tagnet_users us
               ON aa.UserEmail = us.EmailAddress
              AND us.UserFirstName NOT LIKE '%admin%'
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
                                   OR EmailAddress LIKE '%@progisticsdistribution.com')
          AND (@Inbox IS NULL OR EXISTS (
                    SELECT 1
                    FROM dbo.tagnet_CatamaranTMS_Conversation2Group cg
                    JOIN dbo.tagnet_CatamaranTMS_Inbox2Group ig ON ig.GroupId = cg.GroupId
                    JOIN enum.tagnet_CatamaranTMS_Inboxes i ON i.InboxId = ig.InboxId
                    WHERE cg.ConversationId = aa.ConversationID
                      AND i.InboxName IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@Inbox, ','))))
          AND (@Team IS NULL OR EXISTS (
                    SELECT 1
                    FROM dbo.tagnet_CatamaranTMS_Conversation2Group cg
                    JOIN dbo.tagnet_CatamaranTMS_Team2Group t2g ON t2g.GroupId = cg.GroupId
                    JOIN enum.tagnet_CatamaranTMS_Teams tm ON tm.TeamId = t2g.TeamId
                    WHERE cg.ConversationId = aa.ConversationID
                      AND tm.TeamName IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@Team, ','))))

        GROUP BY aa.UserEmail, aa.Source, aa.Action, aa.Type,
                 us.userFirstName + ' ' + us.userLastName, aa.ConversationID
    ),
    norm AS
    (
        SELECT b.UserName,
               b.UserEmail,
               b.Source,
               CASE b.Action WHEN 'Create' THEN 'Created CIDs'
                             WHEN 'Insert' THEN 'Emails'
                             ELSE b.Action END AS Action,
               b.Counts
        FROM base b
        WHERE (@Source   IS NULL OR b.Source = @Source)
    )
    SELECT n.UserName,
           n.UserEmail,
           SUM(CASE WHEN n.Action = 'Created CIDs' AND n.Source = 'CatamaranApp'
                    THEN n.Counts ELSE 0 END) AS Created_CIDs_CatamaranApp,
           SUM(CASE WHEN n.Action = 'Created CIDs' AND n.Source = 'portal'
                    THEN n.Counts ELSE 0 END) AS Created_CIDs_portal,
           SUM(CASE WHEN n.Action = 'Created CIDs' AND n.Source = 'tagnet'
                    THEN n.Counts ELSE 0 END) AS Created_CIDs_tagnet,
           SUM(CASE WHEN n.Action = 'Created CIDs' AND n.Source = 'Tagnext'
                    THEN n.Counts ELSE 0 END) AS Created_CIDs_Tagnext,
           SUM(CASE WHEN n.Action = 'Emails' AND n.Source = 'CatamaranApp'
                    THEN n.Counts ELSE 0 END) AS Emails_CatamaranApp,
           SUM(CASE WHEN n.Action = 'Emails' AND n.Source = 'portal'
                    THEN n.Counts ELSE 0 END) AS Emails_portal,
           SUM(CASE WHEN n.Action = 'Emails' AND n.Source = 'Tagnext'
                    THEN n.Counts ELSE 0 END) AS Emails_Tagnext,
           SUM(n.Counts) AS Grand_Total
    FROM norm n
    WHERE (@Action   IS NULL OR n.Action   = @Action)
      AND (@UserName IS NULL OR n.UserName = @UserName)
    GROUP BY n.UserName, n.UserEmail
    ORDER BY n.UserName, n.UserEmail;
END;
