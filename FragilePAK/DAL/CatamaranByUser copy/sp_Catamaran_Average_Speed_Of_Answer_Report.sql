


CREATE PROCEDURE [dbo].[sp_Catamaran_Average_Speed_Of_Answer_Report] 
	@BeginDate   DATETIME,
	@EndDate     DATETIME,
	@Teams NVARCHAR(MAX) = NULL, -- comma-separated list of team names (e.g. 'Team A,Team B')
	@Groups NVARCHAR(MAX) = NULL -- comma-separated list of group names or ids (e.g. 'Group1,Group2')
AS
BEGIN
    SET NOCOUNT ON;

	IF OBJECT_ID('tempdb..#FilterDate') IS NOT NULL 
			DROP TABLE #FilterDate;

	select cast(@BeginDate as date ) as StartDate 
	,  cast(@EndDate as date)  as EndDate
	into #FilterDate;

	IF OBJECT_ID('tempdb..#ASABase') IS NOT NULL 
			DROP TABLE #ASABase;
	
	IF OBJECT_ID('tempdb..#Base') IS NOT NULL 
			DROP TABLE #Base;
	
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
		into #Base
		from dbo.tagnet_CatamaranTMS_AuditLog AL (NOLOCK)
		left join dbo.tagnet_CatamaranTMS_Conversation2Group c2g (NOLOCK)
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
			 from dbo.tagnet_CatamaranTMS_AuditLog (NOLOCK)
			 where action='Insert'
			 and type ='Group'
			 group by ConversationId
			 having count(distinct value ) =1 
		)
		and al.ConversationId in 
		( 
			select conversationid 
			from dbo.tagnet_CatamaranTMS_AuditLog (NOLOCK)
			group by conversationid 
			having min(cast(DateAdded as date)) between (select StartDate from #FilterDate) 
				and (select EndDate from #FilterDate)
		);
		
			CREATE CLUSTERED INDEX aaaa  ON #Base (ConversationId);

	
	-- Add Coinversations which have only one group 
	with base1 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r2
		from #Base b1
		left join #Base b2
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
	select b1.ConversationId,t.TeamName as Team,i.InboxName,b1.GroupId,g.GroupName,b1.ReportstartDate,b1.ReportEndDate,
	 b1.DateAdded as QuestionTime, b2.DateAdded as AnswerTime
	INTO #ASABase		
	from base2 b1 
	left join base2 b2
	on b1.ConversationId=b2.conversationid 
	and b1.r2=b2.r2-1
	and b1.dateadded!=b2.dateadded
	left join enum.[tagnet_CatamaranTMS_Groups] g (NOLOCK)
	on b1.GroupId = g.GroupId
	left join dbo.tagnet_CatamaranTMS_Team2Group t2g (NOLOCK)
		on b1.GroupId =t2g.GroupId
	left join  enum.tagnet_CatamaranTMS_Teams t (NOLOCK)
		ON t2g.TeamId = t.TeamId
	left join tagnet_CatamaranTMS_Inbox2Group i2g  (NOLOCK)
	on b1.GroupId=i2g.GroupId
	left join enum.tagnet_CatamaranTMS_Inboxes i (NOLOCK)
	on i2g.InboxId=i.InboxId
	where b1.qatype='Q'
	and (
		@Teams IS NULL OR LTRIM(RTRIM(@Teams)) = ''
		or EXISTS (
			SELECT 1 FROM STRING_SPLIT(@Teams, ',') s
			WHERE LTRIM(RTRIM(s.value)) = t.TeamName
		)
	)
	and (
		@Groups IS NULL OR LTRIM(RTRIM(@Groups)) = ''
		or EXISTS 
		(
			SELECT 1 FROM STRING_SPLIT(@Groups, ',') s
			WHERE LTRIM(RTRIM(s.value)) = g.GroupName
		)
	);

	-- Add Coinversations which have more than 1 group associated with one conversation. This is a dirty solution but will provide some visibility to the user
	
	
	IF OBJECT_ID('tempdb..#Base2') IS NOT NULL 
			DROP TABLE #Base2;
	
	 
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
	into #Base2
	from dbo.tagnet_CatamaranTMS_AuditLog AL (NOLOCK)
	left join enum.tagnet_CatamaranTMS_Groups g (NOLOCK)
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
		 from dbo.tagnet_CatamaranTMS_AuditLog (NOLOCK)
		 where action='Insert'
		 and type ='Group'
		 group by ConversationId
		 having count(distinct value ) >1 
	)
	and al.ConversationId in 
	( 
		select conversationid 
		from dbo.tagnet_CatamaranTMS_AuditLog (NOLOCK)
		group by conversationid 
		having min(cast(DateAdded as date)) between (select StartDate from #FilterDate) 
			and (select EndDate from #FilterDate)
	);

	CREATE CLUSTERED INDEX bbbb ON #Base2 (ConversationId);

	With base1 as ( 
		select b1.*,row_number() OVER(partition by b1.conversationid order by b1.dateadded) r2
		from #Base2 b1
		left join #Base2 b2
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
	select b1.ConversationId,t.TeamName as Team,i.InboxName,b1.GroupId,g.GroupName,b1.ReportStartDate,b1.ReportEndDate,
	b1.DateAdded  as QuestionTime, b2.DateAdded as AnswerTime	
	from base2 b1 
	left join base2 b2
		on b1.ConversationId=b2.conversationid 
		and b1.groupid=b2.groupid
		and b1.r2=b2.r2-1
		and b1.dateadded!=b2.dateadded
	left join enum.[tagnet_CatamaranTMS_Groups] g (NOLOCK)
		on b1.GroupId = g.GroupId
	left join tagnet_CatamaranTMS_Inbox2Group i2g  (NOLOCK)
		on b1.GroupId=i2g.GroupId
	left join dbo.tagnet_CatamaranTMS_Team2Group t2g  (NOLOCK)
		on b1.GroupId =t2g.GroupId
	left join  enum.tagnet_CatamaranTMS_Teams t (NOLOCK)
		ON t2g.TeamId = t.TeamId
	left join enum.tagnet_CatamaranTMS_Inboxes i (NOLOCK)
		on i2g.InboxId=i.InboxId
	where b1.qatype='Q'
	and (
		@Teams IS NULL OR LTRIM(RTRIM(@Teams)) = ''
		or EXISTS (
			SELECT 1 FROM STRING_SPLIT(@Teams, ',') s
			WHERE LTRIM(RTRIM(s.value)) = t.TeamName
		)
	)
	and (
		@Groups IS NULL OR LTRIM(RTRIM(@Groups)) = ''
		or EXISTS 
		(
			SELECT 1 FROM STRING_SPLIT(@Groups, ',') s
			WHERE LTRIM(RTRIM(s.value)) = g.GroupName
		)
	);

	 
	-- Move dates forward or backward to get rid of out-of-shift hours/minutes 
	IF OBJECT_ID('tempdb..#ASABase2') IS NOT NULL 
			DROP TABLE #ASABase2;
	select conversationid,a.Team,inboxname,a.groupid,a.groupname,ReportstartDate,ReportEndDate,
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
	left join enum.[tagnet_CatamaranTMS_GroupsWorkingHours] b (NOLOCK)
		on a.GroupId=b.groupId;


	-- Move dates forward or backward to get rid of saturday and sunday  

	IF OBJECT_ID('tempdb..#ASABase3') IS NOT NULL 
			DROP TABLE #ASABase3;
	select a.Team,inboxname,a.groupid,a.groupname,conversationid,ReportstartDate,ReportEndDate,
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
	left join enum.Calendar qd (NOLOCK)
		on cast(a.questiontime as date)=qd.date 
	left join enum.Calendar ad (NOLOCK)
		on cast(a.answertime as date)=ad.date
	left join enum.[tagnet_CatamaranTMS_GroupsWorkingHours] b (NOLOCK)
		on a.GroupId=b.groupId;


	-- get rid of weekend if difference of days is more than 2
	IF OBJECT_ID('tempdb..#ASABase4') IS NOT NULL 
			DROP TABLE #ASABase4;
	SELECT
		a.*, 
		(
			SELECT COUNT(*)
			FROM master.dbo.spt_values (NOLOCK)
			WHERE 
				type = 'P' AND 
				DATEADD(DAY, number, cast(questiontime as date)) <= cast(answertime  as date) AND
				DATENAME(WEEKDAY, DATEADD(DAY, number, questiontime))  IN ('Saturday', 'Sunday')
		) AS WeekendDaysInRange
		,
		(
			SELECT COUNT(*) -1
			FROM master.dbo.spt_values (NOLOCK)
			WHERE 
				type = 'P' AND 
				DATEADD(DAY, number, cast(questiontime as date)) <= cast(answertime  as date) AND
				DATENAME(WEEKDAY, DATEADD(DAY, number, questiontime))  Not IN ('Saturday', 'Sunday')
		) AS WeekdaysInRange
		,
		-- Holidays that fall on a weekday strictly between the question date and the answer date.
		-- Holidays on a weekend are ignored because weekends are already removed above.
		(
			SELECT COUNT(*)
			FROM enum.Calendar c WITH (NOLOCK)
			WHERE 
				c.IsHoliday = 1 AND
				ISNULL(c.IsWeekend, 0) = 0 AND
				c.[Date] > cast(a.questiontime as date) AND
				c.[Date] < cast(a.answertime  as date)
		) AS HolidayWeekdaysInRange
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
					-
						-- Weekday holidays: also remove the working hours of that day
						-- (non-working hours of the day are already removed via WeekdaysInRange)
						case when HolidayWeekdaysInRange > 0
						then HolidayWeekdaysInRange*(24 - Coalesce(NonWorkingHours,12))*60
						else 0
						end 
				end DifferenceInMinutesCalculated
		from #ASABase4 a
		where AnswerTime is not null
	)
	select ReportStartDate 
		,  ReportEndDate,Team,inboxname,GroupName
		,count(distinct conversationid) as CIDCount
		,count(*) as QuestionCount
		,sum(differenceinminutesCalculated) as summinutes
		,sum(differenceinminutesCalculated)/count(*) AverageMinutes
		,OverallAverageMinutes
	from basetable3 a
	left join 
	(
		select sum(differenceinminutesCalculated)/count(*) OverallAverageMinutes
		from basetable3 
	) b
	on 1=1
	group by ReportStartDate 
		,  ReportEndDate,Team,inboxname,GroupName,OverallAverageMinutes
	order by 1,2,3,4,5;
 
END
