/* ===========================================================================
   sp_tagnext_Catamaran_By_User_All_Data_Report
   Tableau source : Workbook "Catamaran By User" > sheet "AllData"
                    (view LUID ef901533-f396-4f5a-b46a-f9d3a681c542)
   Datasource     : embedded "inbounds and outbounds"
                    (LUID efdb38ab-5779-42d4-ae71-086a92a8fa71,
                     custom SQL "Consulta SQL personalizada")
   Shape          : one row per Inbox x Group, no subtotal rows - exactly the
                    six measure columns the sheet shows, in the same order.
                    [CID By Inbox] deliberately repeats across every group of
                    an inbox, matching Tableau.
   Verified       : 2026-10-01..2026-10-31, 8 rows x 6 measures and all six
                    grand totals reconcile to Tableau exactly.
   =========================================================================== */
ALTER PROCEDURE dbo.sp_tagnext_Catamaran_By_User_All_Data_Report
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
    conv_on_group AS
    (
        SELECT gr.GroupId, COUNT(*) AS cnt
        FROM dbo.tagnet_CatamaranTMS_Conversation2Group gr
        JOIN dbo.tagnet_CatamaranTMS_TicketConversations tc ON tc.ConversationId = gr.ConversationId
        WHERE tc.CreatedDate >= @Begin_Date
          AND CAST(tc.CreatedDate AS date) <= @End_Date
        GROUP BY gr.GroupId
    ),
    conv_on_inbox AS
    (
        SELECT ig.InboxId, COUNT(*) AS cnt
        FROM dbo.tagnet_CatamaranTMS_TicketConversations tc
        JOIN dbo.tagnet_CatamaranTMS_Conversation2Group cg ON tc.ConversationId = cg.ConversationId
        JOIN dbo.tagnet_CatamaranTMS_Inbox2Group ig ON cg.GroupId = ig.GroupId
        WHERE tc.CreatedDate >= @Begin_Date
          AND CAST(tc.CreatedDate AS date) <= @End_Date
        GROUP BY ig.InboxId
    ),
    outbound_conv AS
    (
        SELECT gr.GroupId, COUNT(*) AS cnt
        FROM dbo.tagnet_CatamaranTMS_Conversation2Group gr
        JOIN dbo.tagnet_CatamaranTMS_TicketConversations tc ON tc.ConversationId = gr.ConversationId
        WHERE tc.CreatedBy IN (SELECT EmailAddress FROM dbo.tagnet_Users
                                WHERE EmailAddress LIKE '%@fragilepak%'
                                   OR EmailAddress LIKE '%@agentgrid%'
                                   OR EmailAddress LIKE '%@progisticsdistribution%')
          AND tc.CreatedDate >= @Begin_Date
          AND CAST(tc.CreatedDate AS date) <= @End_Date
        GROUP BY gr.GroupId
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
               ISNULL(cog.cnt, 0) AS CID_By_Group,
               ISNULL(coi.cnt, 0) AS CID_By_Inbox,
               ISNULL(oc.cnt, 0)  AS Outbound_CID_By_Group,
               ISNULL(cog.cnt, 0) - ISNULL(oc.cnt, 0) AS Inbound_CID_By_Group,
               ISNULL(om.cnt, 0)  AS OutBound_Emails_By_Group,
               ISNULL(im.cnt, 0)  AS Inbound_Emails_By_Group
        FROM inbox_group ig
        LEFT JOIN conv_on_group  cog ON cog.GroupId = ig.GroupId
        LEFT JOIN conv_on_inbox  coi ON coi.InboxId = ig.InboxId
        LEFT JOIN outbound_conv  oc  ON oc.GroupId  = ig.GroupId
        LEFT JOIN outbound_msg   om  ON om.GroupId  = ig.GroupId
        LEFT JOIN inbound_msg    im  ON im.GroupId  = ig.GroupId
    )
    SELECT InboxName, GroupName, CID_By_Group, CID_By_Inbox,
           Outbound_CID_By_Group, Inbound_CID_By_Group,
           OutBound_Emails_By_Group, Inbound_Emails_By_Group
    FROM detail
    ORDER BY InboxName, GroupName;
END;
