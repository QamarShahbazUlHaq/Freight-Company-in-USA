-- Custom SQL extracted from Tableau workbook: Catamaran By User
-- Project: Customer Service   Workbook ID: ef010622-2b15-4b63-9e40-0472f7e0cd46
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 

aa.UserEmail,
aa.ConversationID,
aa.Source,
aa.Action,
aa.Type,
us.userFirstName + ' ' + us.userlastname as UserName,
COUNT(aa.Action) as Counts

FROM tagnet_CatamaranTMS_AuditLog aa
left join tagnet_users us on aa.UserEmail = us.EmailAddress and us.UserFirstName not like '%admin%'
WHERE 
CONVERT(datetime, CONVERT(datetimeoffset, (aa.dateadded at time zone 'UTC') AT TIME ZONE 'Pacific Standard Time')) >>= <[Parameters].[Parameter 1]>
AND cast((CONVERT(datetime, CONVERT(datetimeoffset, (aa.dateadded at time zone 'UTC') AT TIME ZONE 'Pacific Standard Time'))) as date) <<= <[Parameters].[Parameter 2]>
AND aa.Source IS NOT NULL
AND ISNULL(aa.UserEmail, '') != ''
AND aa.UserEmail NOT LIKE 'catamaran.messages%@fragilepak.com'
--AND (aa.UserEmail like '%@agentgrid.net' OR aa.UserEmail like '%@fragilepak.com')
AND aa.UserEmail NOT IN (SELECT GroupEmail FROM tagnet_CatamaranTMS_Group2Email)
AND ((aa.Action = 'Create' AND aa.Type = 'Ticket Conversation')
OR (aa.Action = 'Create' AND aa.Type = 'Ticket Side Conversation')
OR (aa.Action = 'Insert' AND aa.Type = 'Message' AND aa.Source != 'tagnet'))
AND Source != 'emailBot'
AND aa.UserEmail IN (
SELECT EmailAddress FROM tagnet_Users
WHERE EmailAddress like '%@agentgrid.net'
OR EmailAddress like '%@fragilepak.com'
OR EmailAddress like '%progisticsdistribution.com'
)

Group by  aa.UserEmail, aa.Source, aa.Action, aa.Type, us.userFirstName + ' ' + us.userlastname,aa.ConversationID

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 

aa.UserEmail,
aa.ConversationID,
aa.Source,
aa.Action,
aa.Type,
us.userFirstName + ' ' + us.userlastname as UserName,
COUNT(aa.Action) as Counts

FROM tagnet_CatamaranTMS_AuditLog aa
left join tagnet_users us on aa.UserEmail = us.EmailAddress and us.UserFirstName not like '%admin%'
WHERE 
CONVERT(datetime, CONVERT(datetimeoffset, (aa.dateadded at time zone 'UTC') AT TIME ZONE 'Pacific Standard Time')) >>= <[Parameters].[Parameter 1]>
AND cast((CONVERT(datetime, CONVERT(datetimeoffset, (aa.dateadded at time zone 'UTC') AT TIME ZONE 'Pacific Standard Time'))) as date) <<= <[Parameters].[Parameter 2]>
AND aa.Source IS NOT NULL
AND ISNULL(aa.UserEmail, '') != ''
AND aa.UserEmail NOT LIKE 'catamaran.messages%@fragilepak.com'
--AND (aa.UserEmail like '%@agentgrid.net' OR aa.UserEmail like '%@fragilepak.com')
AND aa.UserEmail NOT IN (SELECT GroupEmail FROM tagnet_CatamaranTMS_Group2Email)
AND ((aa.Action = 'Create' AND aa.Type = 'Ticket Conversation')
OR (aa.Action = 'Create' AND aa.Type = 'Ticket Side Conversation')
OR (aa.Action = 'Insert' AND aa.Type = 'Message' AND aa.Source != 'tagnet'))
AND Source != 'emailBot'
AND aa.UserEmail IN (
SELECT EmailAddress FROM tagnet_Users
WHERE EmailAddress like '%@agentgrid.net'
OR EmailAddress like '%@fragilepak.com'
OR EmailAddress like '%progisticsdistribution.com'
)

Group by  aa.UserEmail, aa.Source, aa.Action, aa.Type, us.userFirstName + ' ' + us.userlastname,aa.ConversationID

-- ===== [3] Data source: inbounds and outbounds | Custom SQL query: Consulta SQL personalizada =====
SELECT 
--*,
--i.InboxId,
i.InboxName,
--g.GroupId,
g.GroupName,
ticketsOnInbox.tcount as TotalTicketsByInbox,
ticketsOnGroup.tcount as TotalTicketsByGroup,
outBoundCreated.tcount as TotalOutboundTicketsByGroup,
-- Would it be worth another query for inbound i dont think there should be edge case...
(ticketsOnGroup.tcount - outBoundCreated.tcount) as TotalInboundTicketsByGroup,
outBoundMessages.tcount as TotalOutBoundMessagesByGroup,
inBoundMessages.tcount as TotalInboundMessagesByGroup
FROM enum.tagnet_CatamaranTMS_Inboxes i

JOIN tagnet_CatamaranTMS_Inbox2Group ig
ON i.InboxId = ig.InboxId
JOIN enum.tagnet_CatamaranTMS_Groups g
ON g.GroupId = ig.GroupId

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND (tc.CreatedDate >>= <[Parameters].[Parameter 1]>)
	AND (Cast(tc.CreatedDate as date) <<= <[Parameters].[Parameter 2]>)
) ticketsOnGroup

CROSS APPLY (
	SELECT COUNT(tc.ConversationId) tcount
FROM tagnet_CatamaranTMS_TicketConversations tc
JOIN tagnet_CatamaranTMS_Conversation2Group cg
ON tc.ConversationId = cg.ConversationId
JOIN tagnet_CatamaranTMS_Inbox2Group ig
ON cg.GroupId = ig.GroupId
WHERE ig.InboxId = i.InboxId
AND (tc.CreatedDate >>= <[Parameters].[Parameter 1]>)
AND (Cast(tc.CreatedDate as date) <<= <[Parameters].[Parameter 2]>)
) ticketsOnInbox

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND CreatedBy IN (
			SELECT EmailAddress FROM tagnet_Users
			WHERE EmailAddress like '%@fragilepak%'
			OR EmailAddress like '%@agentgrid%'
			OR EmailAddress like '%@progisticsdistribution%'
		)
		AND (tc.CreatedDate >>= <[Parameters].[Parameter 1]>)
		AND (Cast(tc.CreatedDate as date) <<= <[Parameters].[Parameter 2]>)
) outboundCreated

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	JOIN tagnet_CatamaranTMS_Conversation2Message cm
	ON tc.ConversationId = cm.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND MessageBy IN (
			SELECT EmailAddress FROM tagnet_Users
			WHERE EmailAddress like '%@fragilepak%'
			OR EmailAddress like '%@agentgrid%'
			OR EmailAddress like '%@progisticsdistribution%'
		)
		AND (cm.DateAdded >>= <[Parameters].[Parameter 1]>)
		AND (Cast(cm.DateAdded as date) <<= <[Parameters].[Parameter 2]>)
) outBoundMessages

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	JOIN tagnet_CatamaranTMS_Conversation2Message cm
	ON tc.ConversationId = cm.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND MessageBy NOT IN (
			SELECT EmailAddress FROM tagnet_Users
			WHERE EmailAddress like '%@fragilepak%'
			OR EmailAddress like '%@agentgrid%'
			OR EmailAddress like '%@progisticsdistribution%'
		)
	AND MessageBy NOT LIKE 'catamaran.messages+%'
	AND (cm.DateAdded >>= <[Parameters].[Parameter 1]>)
	AND (Cast(cm.DateAdded as date) <<= <[Parameters].[Parameter 2]>)
) inBoundMessages

-- ===== [4] Data source: inbounds and outbounds | Custom SQL query: Consulta SQL personalizada =====
SELECT 
--*,
--i.InboxId,
i.InboxName,
--g.GroupId,
g.GroupName,
ticketsOnInbox.tcount as TotalTicketsByInbox,
ticketsOnGroup.tcount as TotalTicketsByGroup,
outBoundCreated.tcount as TotalOutboundTicketsByGroup,
-- Would it be worth another query for inbound i dont think there should be edge case...
(ticketsOnGroup.tcount - outBoundCreated.tcount) as TotalInboundTicketsByGroup,
outBoundMessages.tcount as TotalOutBoundMessagesByGroup,
inBoundMessages.tcount as TotalInboundMessagesByGroup
FROM enum.tagnet_CatamaranTMS_Inboxes i

JOIN tagnet_CatamaranTMS_Inbox2Group ig
ON i.InboxId = ig.InboxId
JOIN enum.tagnet_CatamaranTMS_Groups g
ON g.GroupId = ig.GroupId

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND (tc.CreatedDate >>= <[Parameters].[Parameter 1]>)
	AND (Cast(tc.CreatedDate as date) <<= <[Parameters].[Parameter 2]>)
) ticketsOnGroup

CROSS APPLY (
	SELECT COUNT(tc.ConversationId) tcount
FROM tagnet_CatamaranTMS_TicketConversations tc
JOIN tagnet_CatamaranTMS_Conversation2Group cg
ON tc.ConversationId = cg.ConversationId
JOIN tagnet_CatamaranTMS_Inbox2Group ig
ON cg.GroupId = ig.GroupId
WHERE ig.InboxId = i.InboxId
AND (tc.CreatedDate >>= <[Parameters].[Parameter 1]>)
AND (Cast(tc.CreatedDate as date) <<= <[Parameters].[Parameter 2]>)
) ticketsOnInbox

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND CreatedBy IN (
			SELECT EmailAddress FROM tagnet_Users
			WHERE EmailAddress like '%@fragilepak%'
			OR EmailAddress like '%@agentgrid%'
			OR EmailAddress like '%@progisticsdistribution%'
		)
		AND (tc.CreatedDate >>= <[Parameters].[Parameter 1]>)
		AND (Cast(tc.CreatedDate as date) <<= <[Parameters].[Parameter 2]>)
) outboundCreated

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	JOIN tagnet_CatamaranTMS_Conversation2Message cm
	ON tc.ConversationId = cm.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND MessageBy IN (
			SELECT EmailAddress FROM tagnet_Users
			WHERE EmailAddress like '%@fragilepak%'
			OR EmailAddress like '%@agentgrid%'
			OR EmailAddress like '%@progisticsdistribution%'
		)
		AND (cm.DateAdded >>= <[Parameters].[Parameter 1]>)
		AND (Cast(cm.DateAdded as date) <<= <[Parameters].[Parameter 2]>)
) outBoundMessages

CROSS APPLY (
	SELECT 
		COUNT(gr.ConversationId) tcount 
	FROM tagnet_CatamaranTMS_Conversation2Group gr
	JOIN tagnet_CatamaranTMS_TicketConversations tc
	ON tc.ConversationId = gr.ConversationId
	JOIN tagnet_CatamaranTMS_Conversation2Message cm
	ON tc.ConversationId = cm.ConversationId
	WHERE gr.GroupId = g.GroupId
	AND MessageBy NOT IN (
			SELECT EmailAddress FROM tagnet_Users
			WHERE EmailAddress like '%@fragilepak%'
			OR EmailAddress like '%@agentgrid%'
			OR EmailAddress like '%@progisticsdistribution%'
		)
	AND MessageBy NOT LIKE 'catamaran.messages+%'
	AND (cm.DateAdded >>= <[Parameters].[Parameter 1]>)
	AND (Cast(cm.DateAdded as date) <<= <[Parameters].[Parameter 2]>)
) inBoundMessages

