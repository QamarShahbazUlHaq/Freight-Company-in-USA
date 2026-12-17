-- Custom SQL extracted from Tableau workbook: Catamaran Report
-- Project: Customer Service   Workbook ID: 5cfd5678-e574-445f-8e42-9da5a78f6def
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT  

	tc.[ConversationId]
	,tc.[CreatedBy]
	,tc.[CreatedDate]
	,tc.[ConversationType]
	,tc.[IsUrgent]
	,tc.[Status]
	,tc.[Subject]
	--,tc.[SideConversationOf]
	,grp.GroupName
	,inbox.InboxName
	,messagedate.messagedate
	--,grp.AddedBy
	,c2m.c2mmessage [cnt of messages]
	,ticket.cntofTickets
	,mess.cntofMessages
--	,users.EmailAddress
	,users.UserName
	,case when users.emailaddress is null then 'Inbound' else 'Outbound' end [I/O]


	FROM [tagnet].[dbo].[tagnet_CatamaranTMS_TicketConversations] tc


	outer apply( select grp.groupname, grp.GroupId
	from [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Group] c2g
	join [tagnet].[enum].[tagnet_CatamaranTMS_Groups] grp
	on c2g.ConversationId = tc.ConversationId

	where grp.GroupId = c2g.GroupId


	) grp

	--left join [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Group] c2g on c2g.ConversationId = tc.ConversationId

	--left join [tagnet].[enum].[tagnet_CatamaranTMS_Groups] grp on grp.GroupId = c2g.GroupId

	outer apply ( select count(c2m.message) c2mmessage
	
	from [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Message] c2m 
	where c2m.ConversationId = tc.ConversationId
	group by MessageBy) c2m


	outer apply( select inbox.inboxname
	from [tagnet].[enum].[tagnet_CatamaranTMS_Inboxes] inbox
	join [tagnet].[dbo].[tagnet_CatamaranTMS_Inbox2Group] i2g
	on i2g.InboxId = inbox.InboxId
	where i2g.GroupId = grp.GroupId
	) inbox

	--left join [tagnet].[dbo].[tagnet_CatamaranTMS_Inbox2Group] i2g on i2g.GroupId = grp.GroupId

	--left join [tagnet].[enum].[tagnet_CatamaranTMS_Inboxes] inbox on inbox.InboxId = i2g.InboxId

	outer apply (select max(mess.dateadded) as messagedate
	from [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Message]  mess
	where mess.ConversationId = tc.ConversationId
	) messagedate

		outer apply (select top 1 users.username, users.EmailAddress
	from [tagnet].[dbo].[tagnet_Users] users
	join [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Message] c2m on c2m.ConversationId = tc.ConversationId
	where users.EmailAddress = c2m.MessageBy
	order by CatamaranTMSRoleId


	) users 

		outer apply (select count(type) cntofMessages
	from [tagnet].[dbo].[tagnet_CatamaranTMS_AuditLog] al
	where al.conversationid = tc.conversationid
	and type = 'Message'


	) mess

		outer apply (select count(type) cntofTickets
	from [tagnet].[dbo].[tagnet_CatamaranTMS_AuditLog] al
	where al.conversationid = tc.conversationid
	and type = 'Ticket Conversation'


	) ticket


		
	



	where messagedate.messagedate between <[Parameters].[Parameter 1]> and <[Parameters].[Parameter 2]>
	--and InboxName = 'questions'

	group by
	 tc.[ConversationId]
	,tc.[CreatedBy]
	,tc.[CreatedDate]
	,tc.[ConversationType]
	,tc.[IsUrgent]
	,tc.[Status]
	,tc.[Subject]
	,inbox.InboxName
	,c2m.c2mmessage
	,messagedate.messagedate
	--,tc.[SideConversationOf]
	,grp.GroupName
	,users.UserName
	,ticket.cntofTickets
	,mess.cntofMessages
	
	,users.EmailAddress
	--,grp.AddedBy

-- ===== [2] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT  

	tc.[ConversationId]
	,tc.[CreatedBy]
	,tc.[CreatedDate]
	,tc.[ConversationType]
	,tc.[IsUrgent]
	,tc.[Status]
	,tc.[Subject]
	--,tc.[SideConversationOf]
	,grp.GroupName
	,inbox.InboxName
	,messagedate.messagedate
	--,grp.AddedBy
	,c2m.c2mmessage [cnt of messages]
	,ticket.cntofTickets
	,mess.cntofMessages
--	,users.EmailAddress
	,users.UserName
	,case when users.emailaddress is null then 'Inbound' else 'Outbound' end [I/O]


	FROM [tagnet].[dbo].[tagnet_CatamaranTMS_TicketConversations] tc


	outer apply( select grp.groupname, grp.GroupId
	from [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Group] c2g
	join [tagnet].[enum].[tagnet_CatamaranTMS_Groups] grp
	on c2g.ConversationId = tc.ConversationId

	where grp.GroupId = c2g.GroupId


	) grp

	--left join [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Group] c2g on c2g.ConversationId = tc.ConversationId

	--left join [tagnet].[enum].[tagnet_CatamaranTMS_Groups] grp on grp.GroupId = c2g.GroupId

	outer apply ( select count(c2m.message) c2mmessage
	
	from [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Message] c2m 
	where c2m.ConversationId = tc.ConversationId
	group by MessageBy) c2m


	outer apply( select inbox.inboxname
	from [tagnet].[enum].[tagnet_CatamaranTMS_Inboxes] inbox
	join [tagnet].[dbo].[tagnet_CatamaranTMS_Inbox2Group] i2g
	on i2g.InboxId = inbox.InboxId
	where i2g.GroupId = grp.GroupId
	) inbox

	--left join [tagnet].[dbo].[tagnet_CatamaranTMS_Inbox2Group] i2g on i2g.GroupId = grp.GroupId

	--left join [tagnet].[enum].[tagnet_CatamaranTMS_Inboxes] inbox on inbox.InboxId = i2g.InboxId

	outer apply (select max(mess.dateadded) as messagedate
	from [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Message]  mess
	where mess.ConversationId = tc.ConversationId
	) messagedate

		outer apply (select top 1 users.username, users.EmailAddress
	from [tagnet].[dbo].[tagnet_Users] users
	join [tagnet].[dbo].[tagnet_CatamaranTMS_Conversation2Message] c2m on c2m.ConversationId = tc.ConversationId
	where users.EmailAddress = c2m.MessageBy
	order by CatamaranTMSRoleId


	) users 

		outer apply (select count(type) cntofMessages
	from [tagnet].[dbo].[tagnet_CatamaranTMS_AuditLog] al
	where al.conversationid = tc.conversationid
	and type = 'Message'


	) mess

		outer apply (select count(type) cntofTickets
	from [tagnet].[dbo].[tagnet_CatamaranTMS_AuditLog] al
	where al.conversationid = tc.conversationid
	and type = 'Ticket Conversation'


	) ticket


		
	



	where messagedate.messagedate between <[Parameters].[Parameter 1]> and <[Parameters].[Parameter 2]>
	--and InboxName = 'questions'

	group by
	 tc.[ConversationId]
	,tc.[CreatedBy]
	,tc.[CreatedDate]
	,tc.[ConversationType]
	,tc.[IsUrgent]
	,tc.[Status]
	,tc.[Subject]
	,inbox.InboxName
	,c2m.c2mmessage
	,messagedate.messagedate
	--,tc.[SideConversationOf]
	,grp.GroupName
	,users.UserName
	,ticket.cntofTickets
	,mess.cntofMessages
	
	,users.EmailAddress
	--,grp.AddedBy

