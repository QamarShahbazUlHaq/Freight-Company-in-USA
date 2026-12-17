/* ===========================================================================
   sp_tagnext_Catamaran_By_User_Inbounds_Outbounds_Emails_By_Group_Report
   Tableau source : Workbook "Catamaran By User"
                    > sheet "Inbounds and Outbounds Emails by groups and view"
                    (view LUID 834b2df0-658c-4686-84d4-e3197a13777b)
   Datasource     : embedded "inbounds and outbounds"
                    (LUID efdb38ab-5779-42d4-ae71-086a92a8fa71)

   Shape          : matches the view
                    1. one "Grand Total" row (InboxName = 'Grand Total')
                    2. for each InboxName: a "Total" row (GroupName = 'Total'),
                       then that inbox's groups alphabetically
                    Repeated InboxName on group rows is the only cosmetic
                    difference - the view blank-fills it.

   Measures       : Inbound / Outbound messages by group (no CID columns - this view shows emails only)
   Verified       : 2026-10-01..2026-10-31 grand total and group rows reconcile
                    to Tableau exactly (see test workbook).
   =========================================================================== */
ALTER PROCEDURE dbo.sp_tagnext_Catamaran_By_User_Inbounds_Outbounds_Emails_By_Group_Report
    @Begin_Date DATE,
    @End_Date   DATE,
    @Inbox      NVARCHAR(MAX) = NULL,  -- comma-separated inbox names, e.g. 'Questions,Athena'
    @Team       NVARCHAR(MAX) = NULL   -- comma-separated team names, e.g. 'Escalations,Customer Care'
AS
BEGIN
    SET NOCOUNT ON;

    IF @Begin_Date IS NULL OR @End_Date IS NULL
    BEGIN
        RAISERROR('@Begin_Date and @End_Date are required.', 16, 1);
        RETURN;
    END;

    ;WITH inbox_group AS
    (
        SELECT i.InboxId, i.InboxName, g.GroupId, g.GroupName
        FROM enum.tagnet_CatamaranTMS_Inboxes i
        JOIN dbo.tagnet_CatamaranTMS_Inbox2Group ig ON ig.InboxId = i.InboxId
        JOIN enum.tagnet_CatamaranTMS_Groups g ON g.GroupId = ig.GroupId
        WHERE (@Inbox IS NULL
               OR i.InboxName IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@Inbox, ',')))
          AND (@Team IS NULL
               OR EXISTS (SELECT 1
                          FROM dbo.tagnet_CatamaranTMS_Team2Group t2g
                          JOIN enum.tagnet_CatamaranTMS_Teams tm ON tm.TeamId = t2g.TeamId
                          WHERE t2g.GroupId = g.GroupId
                            AND tm.TeamName IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@Team, ','))))
    ),
    outbound_msg AS
    (
        SELECT gr.GroupId, COUNT(*) AS cnt
        FROM dbo.tagnet_CatamaranTMS_Conversation2Group gr
        JOIN dbo.tagnet_CatamaranTMS_TicketConversations tc ON tc.ConversationId = gr.ConversationId
        JOIN dbo.tagnet_CatamaranTMS_Conversation2Message cm ON tc.ConversationId = cm.ConversationId
        WHERE cm.MessageBy IN (SELECT EmailAddress FROM dbo.tagnet_Users
                                WHERE EmailAddress LIKE '%@fragilepak%'
                                   OR EmailAddress LIKE '%@agentgrid%'
                                   OR EmailAddress LIKE '%@progisticsdistribution%')
          AND cm.DateAdded >= @Begin_Date
          AND CAST(cm.DateAdded AS date) <= @End_Date
        GROUP BY gr.GroupId
    ),
    inbound_msg AS
    (
        SELECT gr.GroupId, COUNT(*) AS cnt
        FROM dbo.tagnet_CatamaranTMS_Conversation2Group gr
        JOIN dbo.tagnet_CatamaranTMS_TicketConversations tc ON tc.ConversationId = gr.ConversationId
        JOIN dbo.tagnet_CatamaranTMS_Conversation2Message cm ON tc.ConversationId = cm.ConversationId
        WHERE cm.MessageBy NOT IN (SELECT EmailAddress FROM dbo.tagnet_Users
                                    WHERE EmailAddress LIKE '%@fragilepak%'
                                       OR EmailAddress LIKE '%@agentgrid%'
                                       OR EmailAddress LIKE '%@progisticsdistribution%')
          AND cm.MessageBy NOT LIKE 'catamaran.messages+%'
          AND cm.DateAdded >= @Begin_Date
          AND CAST(cm.DateAdded AS date) <= @End_Date
        GROUP BY gr.GroupId
    ),
    detail AS
    (
        SELECT ig.InboxName,
               ig.GroupName,
               ISNULL(im.cnt, 0) AS Inbound_Emails_By_Group,
               ISNULL(om.cnt, 0) AS OutBound_Emails_By_Group
        FROM inbox_group ig
        LEFT JOIN inbound_msg  im ON im.GroupId = ig.GroupId
        LEFT JOIN outbound_msg om ON om.GroupId = ig.GroupId
    ),
    out_rows AS
    (
        -- 1. grand total (sorts first: empty sort keys)
        SELECT CAST('' AS NVARCHAR(200))  AS Sort_Inbox,
               CAST('' AS NVARCHAR(200))  AS Sort_Group,
               CAST('Grand Total' AS NVARCHAR(200)) AS InboxName,
               CAST(NULL AS NVARCHAR(200)) AS GroupName,
               SUM(Inbound_Emails_By_Group)   AS Inbound_Emails_By_Group,
               SUM(OutBound_Emails_By_Group)  AS OutBound_Emails_By_Group
        FROM detail

        UNION ALL

        -- 2. per-inbox total (sorts before the inbox's groups)
        SELECT d.InboxName, '', d.InboxName, 'Total',
               SUM(d.Inbound_Emails_By_Group), SUM(d.OutBound_Emails_By_Group)
        FROM detail d
        GROUP BY d.InboxName

        UNION ALL

        -- 3. detail rows
        SELECT d.InboxName, d.GroupName, d.InboxName, d.GroupName,
               d.Inbound_Emails_By_Group, d.OutBound_Emails_By_Group
        FROM detail d
    )
    SELECT InboxName, GroupName, Inbound_Emails_By_Group, OutBound_Emails_By_Group
    FROM out_rows
    ORDER BY Sort_Inbox, Sort_Group;
END;
