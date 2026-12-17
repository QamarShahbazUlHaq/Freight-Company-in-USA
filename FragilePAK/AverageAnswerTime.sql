
USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[sp_Catamaran_Average_Speed_Of_Answer_Report]    Script Date: 8/28/2025 10:23:33 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

alter PROCEDURE [dbo].[sp_Catamaran_Average_Speed_Of_Answer_Report]
    (@StartDate DATETIME, @EndDate DATETIME)
AS
BEGIN
    SET NOCOUNT ON;

	IF OBJECT_ID('tempdb..#FilterDate') IS NOT NULL 
			DROP TABLE #FilterDate;

	select cast(@StartDate as date ) as StartDate 
	,  cast(@EndDate as date)  as EndDate
	into #FilterDate;

	IF OBJECT_ID('tempdb..#ASABase') IS NOT NULL 
			DROP TABLE #ASABase;
	
	-- Add Coinversations which have only one group 
	with Base as
	(
		select 
		case 
			when type='Group' and action='insert' 	and useremail not like '%agentgrid.net'	then 'Q'
			--when type='Status' and value='Open : All' 		then 'Q'
			when type='status' and value like 'Pending%' then 'A'
			when Type='Message' and UserEmail like '%agentgrid.net%' 		then 'A' 
			when Type='Message' and UserEmail not like '%agentgrid.net%' 		then 'Q' 
			else 'A' 
		end as QAType, 
		row_number() OVER(partition by al.conversationid order by al.dateadded,al.type desc ) as r,
		c2g.GroupId,
		AL.conversationid,DATEADD(HOUR, -8, AL.DateAdded) DateAdded,type,value
		,(select StartDate from #FilterDate) as [ReportStartDate] 
		,(select EndDate from #FilterDate) as [ReportEndDate]
		from tagnet_CatamaranTMS_AuditLog AL
		left join tagnet_CatamaranTMS_Conversation2Group c2g
		on al.ConversationId=c2g.ConversationId
		where --al.ConversationId=411922 and 
		(
			type in ('Group','message')
			or ( type ='Status' and value like 'Pending%')
		)
		and useremail != 'System'
		and UserEmail != 'user_dd5d32@example.com'
		and al.ConversationId in 
		( 
			 select conversationid 
			 from tagnet_CatamaranTMS_AuditLog
			 where action='Insert'
			 and type ='Group'
			 group by ConversationId
			 having count(distinct value ) =1 
		)
		and al.ConversationId in 
		( 
			select conversationid 
			from tagnet_CatamaranTMS_AuditLog
			group by conversationid 
			having min(cast(DateAdded as date)) between (select StartDate from #FilterDate) 
				and (select EndDate from #FilterDate)
		)
	)
	,base1 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r2
		from base b1
		left join base b2
		on b1.conversationid=b2.conversationid
		and b1.r=b2.r+1
		where	(b1.dateadded != coalesce(b2.dateadded ,'9999-12-31') ) 
	)
	,base2 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r3
		from base1 b1
		left join base1 b2
		on b1.conversationid=b2.conversationid
		and b1.r=b2.r+1
		where (b1.qatype != coalesce(b2.qatype,'z') ) 

	)
	select b1.ConversationId,i.InboxName,b1.GroupId,g.GroupName,b1.ReportstartDate,b1.ReportEndDate,
	 b1.DateAdded as QuestionTime, b2.DateAdded as AnswerTime
	INTO #ASABase		
	from base2 b1 
	left join base2 b2
	on b1.ConversationId=b2.conversationid 
	and b1.r2=b2.r2-1
	and b1.dateadded!=b2.dateadded
	left join enum.[tagnet_CatamaranTMS_Groups] g
	on b1.GroupId = g.GroupId
	left join tagnet_CatamaranTMS_Inbox2Group i2g 
	on b1.GroupId=i2g.GroupId
	left join enum.tagnet_CatamaranTMS_Inboxes i
	on i2g.InboxId=i.InboxId
	where b1.qatype='Q';

	-- Add Coinversations which have more than 1 group associated with one conversation. This is a dirty solution but will provide some visibility to the user
	with Base as
	(
		select 
		case 
			when type='Group' and action='insert' 	and useremail not like '%agentgrid.net'	then 'Q'
			--when type='Status' and value='Open : All' 		then 'Q'
			when type='status' and value like 'Pending%' then 'A'
			when Type='Message' and UserEmail like '%agentgrid.net%' 		then 'A' 
			when Type='Message' and UserEmail not like '%agentgrid.net%' 		then 'Q' 
			else 'A' 
		end as QAType, 
		row_number() OVER(partition by al.conversationid,g.groupid order by al.dateadded,al.type desc) as r,
		g.groupId,
		AL.conversationid,DATEADD(HOUR, -8, AL.DateAdded) DateAdded,type,value
		,(select StartDate from #FilterDate) as [ReportStartDate] 
		,(select EndDate from #FilterDate) as [ReportEndDate]
		
		from tagnet_CatamaranTMS_AuditLog AL
		left join enum.tagnet_CatamaranTMS_Groups g
		on LTRIM(SUBSTRING(al.value, CHARINDEX(':', al.value) + 1, LEN(al.value)))=g.GroupName
		where --al.ConversationId=411922 and 
		(
			type in ('Group')
			or ( type ='Status' and value like 'Pending%')
		)
		and useremail != 'System'
		and UserEmail != 'user_dd5d32@example.com'
		and al.ConversationId in 
		( 
			 select conversationid 
			 from tagnet_CatamaranTMS_AuditLog
			 where action='Insert'
			 and type ='Group'
			 group by ConversationId
			 having count(distinct value ) >1 
		)
		and al.ConversationId in 
		( 
			select conversationid 
			from tagnet_CatamaranTMS_AuditLog
			group by conversationid 
			having min(cast(DateAdded as date)) between (select StartDate from #FilterDate) 
				and (select EndDate from #FilterDate)
		)
	)
	,base1 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r2
		from base b1
		left join base b2
		on b1.conversationid=b2.conversationid
		and b1.groupId = b2.groupId 
		and b1.r=b2.r+1
		where (b1.dateadded != coalesce(b2.dateadded ,'9999-12-31') )  
	)
	,base2 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r3
		from base1 b1
		left join base1 b2
		on b1.conversationid=b2.conversationid
		and b1.groupId = b2.groupId 
		and b1.r=b2.r+1
		where  (b1.qatype != coalesce(b2.qatype,'z') ) 
	 
	)
	insert INTO #ASABase 
	select b1.ConversationId,i.InboxName,b1.GroupId,g.GroupName,b1.ReportStartDate,b1.ReportEndDate,
	b1.DateAdded  as QuestionTime, b2.DateAdded as AnswerTime	
	from base2 b1 
	left join base2 b2
		on b1.ConversationId=b2.conversationid 
		and b1.groupid=b2.groupid
		and b1.r2=b2.r2-1
		and b1.dateadded!=b2.dateadded
	left join enum.[tagnet_CatamaranTMS_Groups] g
		on b1.GroupId = g.GroupId
	left join tagnet_CatamaranTMS_Inbox2Group i2g 
		on b1.GroupId=i2g.GroupId
	left join enum.tagnet_CatamaranTMS_Inboxes i
		on i2g.InboxId=i.InboxId
	where b1.qatype='Q';

	 
	-- Move dates forward or backward to get rid of out-of-shift hours/minutes 
	IF OBJECT_ID('tempdb..#ASABase2') IS NOT NULL 
			DROP TABLE #ASABase2;
	select conversationid,inboxname,a.groupid,a.groupname,ReportstartDate,ReportEndDate,
	case 
			when cast(questiontime as time)<b.starttime
			then CAST(cast(questiontime as date) AS DATETIME) + CAST(b.starttime AS DATETIME)
			when cast(questiontime as time)>b.endtime
			then CAST(DATEADD(DAY, 1, cast(questiontime as date))  AS DATETIME) + CAST(b.starttime AS DATETIME)
			else questiontime
		end questiontime,
	case 
			when cast(answertime as time)>b.endtime 
			then CAST(cast(answertime as date) AS DATETIME) + CAST(b.endtime AS DATETIME)
			when cast(answertime as time)<b.starttime
			then CAST(DATEADD(DAY, -1, cast(answertime as date))  AS DATETIME) + CAST(b.endtime AS DATETIME)
			else answertime
			end answertime 
	INTO #ASABase2
	from #ASABase a
	left join enum.[tagnet_CatamaranTMS_GroupsWorkingHours] b
		on a.GroupId=b.groupId;


	-- Move dates forward or backward to get rid of saturday and sunday  

	IF OBJECT_ID('tempdb..#ASABase3') IS NOT NULL 
			DROP TABLE #ASABase3;
	select b.team as Team,inboxname,a.groupid,a.groupname,conversationid,ReportstartDate,ReportEndDate,
	case when qd.WeekdayName = 'Saturday'
		then  CAST(DATEADD(DAY, 2, cast(questiontime as date))  AS DATETIME) + CAST(b.starttime AS DATETIME)
		 when qd.WeekdayName = 'Sunday'
		then  CAST(DATEADD(DAY, 1, cast(questiontime as date))  AS DATETIME) + CAST(b.starttime AS DATETIME)
		else questiontime 
		end as questiontime, 
	case when ad.weekdayname = 'saturday'
		then  CAST(DATEADD(DAY, -1, cast(answertime as date))  AS DATETIME) + CAST(b.endtime AS DATETIME)
		 when ad.weekdayname = 'Sunday'
		then  CAST(DATEADD(DAY, -2, cast(answertime as date))  AS DATETIME) + CAST(b.endtime AS DATETIME)
		else answertime 
		end as AnswerTime, b.NonWorkingHours
	INTO #ASABase3
	from #ASABase2 a
	left join enum.Calendar qd
		on cast(a.questiontime as date)=qd.date 
	left join enum.Calendar ad
		on cast(a.answertime as date)=ad.date   
	left join enum.[tagnet_CatamaranTMS_GroupsWorkingHours] b
		on a.GroupId=b.groupId;


	-- get rid of weekend if difference of days is more than 2
	IF OBJECT_ID('tempdb..#ASABase4') IS NOT NULL 
			DROP TABLE #ASABase4;
	SELECT
		a.*, 
		(
			SELECT COUNT(*)
			FROM master.dbo.spt_values 
			WHERE 
				type = 'P' AND 
				DATEADD(DAY, number, cast(questiontime as date)) <= cast(answertime  as date) AND
				DATENAME(WEEKDAY, DATEADD(DAY, number, questiontime))  IN ('Saturday', 'Sunday')
		) AS WeekendDaysInRange
		,
		(
			SELECT COUNT(*) -1
			FROM master.dbo.spt_values 
			WHERE 
				type = 'P' AND 
				DATEADD(DAY, number, cast(questiontime as date)) <= cast(answertime  as date) AND
				DATENAME(WEEKDAY, DATEADD(DAY, number, questiontime))  Not IN ('Saturday', 'Sunday')
		) AS WeekdaysInRange
	INTO #ASABase4
	FROM #ASABase3 a;

		
	with basetable3
	as 
	(
		 select a.* ,
			Case when DATEDIFF(MINUTE, a.QuestionTime, a.AnswerTime) <0 
				then 0 
				else DATEDIFF(MINUTE, a.QuestionTime, a.AnswerTime) 
					-
						case when WeekendDaysInRange > 0
						then WeekendDaysInRange*24*60
						else 0
						end 
					-
						case when WeekdaysInRange > 0
						then WeekdaysInRange*Coalesce(NonWorkingHours,12)*60
						else 0
						end 
				end DifferenceInMinutesCalculated
		from #ASABase4 a
		where AnswerTime is not null
	)
	select ReportStartDate 
		,  ReportEndDate,Team,inboxname,GroupName,count(distinct conversationid) as CIDCount,count(*) as QuestionCount,sum(differenceinminutesCalculated) as summinutes, sum(differenceinminutesCalculated)/count(*) AverageMinutes
	from basetable3 
	group by ReportStartDate 
		,  ReportEndDate,Team,inboxname,GroupName
	order by 1,2,3,4,5;
/*
	 select a.* ,
			Case when DATEDIFF(MINUTE, a.QuestionTime, a.AnswerTime) <0 
				then 0 
				else DATEDIFF(MINUTE, a.QuestionTime, a.AnswerTime) 
					-
						case when WeekendDaysInRange > 0
						then WeekendDaysInRange*24*60
						else 0
						end 
					-
						case when WeekdaysInRange > 0
						then WeekdaysInRange*Coalesce(NonWorkingHours,12)*60
						else 0
						end 
				end DifferenceInMinutesCalculated
		from #ASABase4 a
		where AnswerTime is not null;
*/
END
GO
	 













USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[sp_Catamaran_Average_Speed_Of_Answer_RAW_DATA_Report]    Script Date: 8/28/2025 10:23:33 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

alter PROCEDURE [dbo].[sp_Catamaran_Average_Speed_Of_Answer_Raw_Data_Report]
    (@StartDate DATETIME, @EndDate DATETIME)
AS
BEGIN
    SET NOCOUNT ON;

	IF OBJECT_ID('tempdb..#FilterDate') IS NOT NULL 
			DROP TABLE #FilterDate;

	select cast(@StartDate as date ) as StartDate 
	,  cast(@EndDate as date)  as EndDate
	into #FilterDate;

	IF OBJECT_ID('tempdb..#ASABase') IS NOT NULL 
			DROP TABLE #ASABase;
	
	-- Add Coinversations which have only one group 
	with Base as
	(
		select 
		case 
			when type='Group' and action='insert' 	and useremail not like '%agentgrid.net'	then 'Q'
			--when type='Status' and value='Open : All' 		then 'Q'
			when type='status' and value like 'Pending%' then 'A'
			when Type='Message' and UserEmail like '%agentgrid.net%' 		then 'A' 
			when Type='Message' and UserEmail not like '%agentgrid.net%' 		then 'Q' 
			else 'A' 
		end as QAType, 
		row_number() OVER(partition by al.conversationid order by al.dateadded,al.type desc ) as r,
		c2g.GroupId,
		AL.conversationid,DATEADD(HOUR, -8, AL.DateAdded) DateAdded,type,value
		,(select StartDate from #FilterDate) as [ReportStartDate] 
		,(select EndDate from #FilterDate) as [ReportEndDate]
		from tagnet_CatamaranTMS_AuditLog AL
		left join tagnet_CatamaranTMS_Conversation2Group c2g
		on al.ConversationId=c2g.ConversationId
		where --al.ConversationId=411922 and 
		(
			type in ('Group','message')
			or ( type ='Status' and value like 'Pending%')
		)
		and useremail != 'System'
		and UserEmail != 'user_dd5d32@example.com'
		and al.ConversationId in 
		( 
			 select conversationid 
			 from tagnet_CatamaranTMS_AuditLog
			 where action='Insert'
			 and type ='Group'
			 group by ConversationId
			 having count(distinct value ) =1 
		)
		and al.ConversationId in 
		( 
			select conversationid 
			from tagnet_CatamaranTMS_AuditLog
			group by conversationid 
			having min(cast(DateAdded as date)) between (select StartDate from #FilterDate) 
				and (select EndDate from #FilterDate)
		)
	)
	,base1 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r2
		from base b1
		left join base b2
		on b1.conversationid=b2.conversationid
		and b1.r=b2.r+1
		where	(b1.dateadded != coalesce(b2.dateadded ,'9999-12-31') ) 
	)
	,base2 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r3
		from base1 b1
		left join base1 b2
		on b1.conversationid=b2.conversationid
		and b1.r=b2.r+1
		where (b1.qatype != coalesce(b2.qatype,'z') ) 

	)
	select b1.ConversationId,i.InboxName,b1.GroupId,g.GroupName,b1.ReportstartDate,b1.ReportEndDate,
	 b1.DateAdded as QuestionTime, b2.DateAdded as AnswerTime
	INTO #ASABase		
	from base2 b1 
	left join base2 b2
	on b1.ConversationId=b2.conversationid 
	and b1.r2=b2.r2-1
	and b1.dateadded!=b2.dateadded
	left join enum.[tagnet_CatamaranTMS_Groups] g
	on b1.GroupId = g.GroupId
	left join tagnet_CatamaranTMS_Inbox2Group i2g 
	on b1.GroupId=i2g.GroupId
	left join enum.tagnet_CatamaranTMS_Inboxes i
	on i2g.InboxId=i.InboxId
	where b1.qatype='Q';

	-- Add Coinversations which have more than 1 group associated with one conversation. This is a dirty solution but will provide some visibility to the user
	with Base as
	(
		select 
		case 
			when type='Group' and action='insert' 	and useremail not like '%agentgrid.net'	then 'Q'
			--when type='Status' and value='Open : All' 		then 'Q'
			when type='status' and value like 'Pending%' then 'A'
			when Type='Message' and UserEmail like '%agentgrid.net%' 		then 'A' 
			when Type='Message' and UserEmail not like '%agentgrid.net%' 		then 'Q' 
			else 'A' 
		end as QAType, 
		row_number() OVER(partition by al.conversationid,g.groupid order by al.dateadded,al.type desc) as r,
		g.groupId,
		AL.conversationid,DATEADD(HOUR, -8, AL.DateAdded) DateAdded,type,value
		,(select StartDate from #FilterDate) as [ReportStartDate] 
		,(select EndDate from #FilterDate) as [ReportEndDate]
		
		from tagnet_CatamaranTMS_AuditLog AL
		left join enum.tagnet_CatamaranTMS_Groups g
		on LTRIM(SUBSTRING(al.value, CHARINDEX(':', al.value) + 1, LEN(al.value)))=g.GroupName
		where --al.ConversationId=411922 and 
		(
			type in ('Group')
			or ( type ='Status' and value like 'Pending%')
		)
		and useremail != 'System'
		and UserEmail != 'user_dd5d32@example.com'
		and al.ConversationId in 
		( 
			 select conversationid 
			 from tagnet_CatamaranTMS_AuditLog
			 where action='Insert'
			 and type ='Group'
			 group by ConversationId
			 having count(distinct value ) >1 
		)
		and al.ConversationId in 
		( 
			select conversationid 
			from tagnet_CatamaranTMS_AuditLog
			group by conversationid 
			having min(cast(DateAdded as date)) between (select StartDate from #FilterDate) 
				and (select EndDate from #FilterDate)
		)
	)
	,base1 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r2
		from base b1
		left join base b2
		on b1.conversationid=b2.conversationid
		and b1.groupId = b2.groupId 
		and b1.r=b2.r+1
		where (b1.dateadded != coalesce(b2.dateadded ,'9999-12-31') )  
	)
	,base2 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r3
		from base1 b1
		left join base1 b2
		on b1.conversationid=b2.conversationid
		and b1.groupId = b2.groupId 
		and b1.r=b2.r+1
		where  (b1.qatype != coalesce(b2.qatype,'z') ) 
	 
	)
	insert INTO #ASABase 
	select b1.ConversationId,i.InboxName,b1.GroupId,g.GroupName,b1.ReportStartDate,b1.ReportEndDate,
	b1.DateAdded  as QuestionTime, b2.DateAdded as AnswerTime	
	from base2 b1 
	left join base2 b2
		on b1.ConversationId=b2.conversationid 
		and b1.groupid=b2.groupid
		and b1.r2=b2.r2-1
		and b1.dateadded!=b2.dateadded
	left join enum.[tagnet_CatamaranTMS_Groups] g
		on b1.GroupId = g.GroupId
	left join tagnet_CatamaranTMS_Inbox2Group i2g 
		on b1.GroupId=i2g.GroupId
	left join enum.tagnet_CatamaranTMS_Inboxes i
		on i2g.InboxId=i.InboxId
	where b1.qatype='Q';

	 
	-- Move dates forward or backward to get rid of out-of-shift hours/minutes 
	IF OBJECT_ID('tempdb..#ASABase2') IS NOT NULL 
			DROP TABLE #ASABase2;
	select conversationid,inboxname,a.groupid,a.groupname,ReportstartDate,ReportEndDate,
	case 
			when cast(questiontime as time)<b.starttime
			then CAST(cast(questiontime as date) AS DATETIME) + CAST(b.starttime AS DATETIME)
			when cast(questiontime as time)>b.endtime
			then CAST(DATEADD(DAY, 1, cast(questiontime as date))  AS DATETIME) + CAST(b.starttime AS DATETIME)
			else questiontime
		end questiontime,
	case 
			when cast(answertime as time)>b.endtime 
			then CAST(cast(answertime as date) AS DATETIME) + CAST(b.endtime AS DATETIME)
			when cast(answertime as time)<b.starttime
			then CAST(DATEADD(DAY, -1, cast(answertime as date))  AS DATETIME) + CAST(b.endtime AS DATETIME)
			else answertime
			end answertime 
	INTO #ASABase2
	from #ASABase a
	left join enum.[tagnet_CatamaranTMS_GroupsWorkingHours] b
		on a.GroupId=b.groupId;


	-- Move dates forward or backward to get rid of saturday and sunday  

	IF OBJECT_ID('tempdb..#ASABase3') IS NOT NULL 
			DROP TABLE #ASABase3;
	select b.team as Team,inboxname,a.groupid,a.groupname,conversationid,ReportstartDate,ReportEndDate,
	case when qd.WeekdayName = 'Saturday'
		then  CAST(DATEADD(DAY, 2, cast(questiontime as date))  AS DATETIME) + CAST(b.starttime AS DATETIME)
		 when qd.WeekdayName = 'Sunday'
		then  CAST(DATEADD(DAY, 1, cast(questiontime as date))  AS DATETIME) + CAST(b.starttime AS DATETIME)
		else questiontime 
		end as questiontime, 
	case when ad.weekdayname = 'saturday'
		then  CAST(DATEADD(DAY, -1, cast(answertime as date))  AS DATETIME) + CAST(b.endtime AS DATETIME)
		 when ad.weekdayname = 'Sunday'
		then  CAST(DATEADD(DAY, -2, cast(answertime as date))  AS DATETIME) + CAST(b.endtime AS DATETIME)
		else answertime 
		end as AnswerTime, b.NonWorkingHours
	INTO #ASABase3
	from #ASABase2 a
	left join enum.Calendar qd
		on cast(a.questiontime as date)=qd.date 
	left join enum.Calendar ad
		on cast(a.answertime as date)=ad.date   
	left join enum.[tagnet_CatamaranTMS_GroupsWorkingHours] b
		on a.GroupId=b.groupId;


	-- get rid of weekend if difference of days is more than 2
	IF OBJECT_ID('tempdb..#ASABase4') IS NOT NULL 
			DROP TABLE #ASABase4;
	SELECT
		a.*, 
		(
			SELECT COUNT(*)
			FROM master.dbo.spt_values 
			WHERE 
				type = 'P' AND 
				DATEADD(DAY, number, cast(questiontime as date)) <= cast(answertime  as date) AND
				DATENAME(WEEKDAY, DATEADD(DAY, number, questiontime))  IN ('Saturday', 'Sunday')
		) AS WeekendDaysInRange
		,
		(
			SELECT COUNT(*) -1
			FROM master.dbo.spt_values 
			WHERE 
				type = 'P' AND 
				DATEADD(DAY, number, cast(questiontime as date)) <= cast(answertime  as date) AND
				DATENAME(WEEKDAY, DATEADD(DAY, number, questiontime))  Not IN ('Saturday', 'Sunday')
		) AS WeekdaysInRange
	INTO #ASABase4
	FROM #ASABase3 a;

 
	 select a.* ,
			Case when DATEDIFF(MINUTE, a.QuestionTime, a.AnswerTime) <0 
				then 0 
				else DATEDIFF(MINUTE, a.QuestionTime, a.AnswerTime) 
					-
						case when WeekendDaysInRange > 0
						then WeekendDaysInRange*24*60
						else 0
						end 
					-
						case when WeekdaysInRange > 0
						then WeekdaysInRange*Coalesce(NonWorkingHours,12)*60
						else 0
						end 
				end DifferenceInMinutesCalculated
		from #ASABase4 a ;
 
END
GO
	 



exec [dbo].[sp_Catamaran_Average_Speed_Of_Answer_Report]
     @StartDate ='2025-06-25', @EndDate = '2025-06-25' 
