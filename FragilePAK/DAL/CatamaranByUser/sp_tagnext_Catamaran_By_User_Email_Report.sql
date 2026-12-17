/* ===========================================================================
   sp_tagnext_Catamaran_By_User_Email_Report
   Tableau source : Project "Customer Service" > Workbook "Catamaran By User"
                    > sheet "Catamaran Email Report"
                    (view LUID 7cc3ccbc-d71f-4236-944c-94d19b9c1bd7)
   Datasource     : embedded "Custom SQL Query (tagnet)"
                    (LUID ed3aad45-509b-422d-837e-5794bf6d668f)

   Shape          : ONE ROW PER USER, matching the Tableau crosstab
                    (rows = UserName / UserEmail, measures = Created CIDs and
                    Emails pivoted by Source, plus Grand Total).

                    | UserName | UserEmail | Created CIDs: CatamaranApp |
                    |          |           |   portal | tagnet | Tagnext  |
                    |          |           | Emails: CatamaranApp | portal |
                    |          |           |   Tagnext | Grand Total |

   Notes
   - Source values are compared case-insensitively, so 'tagnet' and 'Tagnet'
     fold into one column, matching the single 'tagnet' column in the view.
   - The column set is pinned to the sources present in the view on 2026-11-05.
     If a new Source (e.g. 'CatamaranApp-V2', 'Tagnext') starts appearing, its
     counts still roll into Grand_Total; add a matching CASE column to show it.
   =========================================================================== */
ALTER PROCEDURE dbo.sp_tagnext_Catamaran_By_User_Email_Report
    @Begin_Date DATE,
    @End_Date   DATE,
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
                                   OR EmailAddress LIKE '%progisticsdistribution.com')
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
    GROUP BY n.UserName, n.UserEmail
    ORDER BY n.UserName, n.UserEmail;
END;
