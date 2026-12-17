/*

IF OBJECT_ID('tempdb..#notecodes') IS NOT NULL 
        DROP TABLE #notecodes;

SELECT
	PartnerPrimaryOrderID,
	onn.NoteCode,
	onnd.notedescription,
	min(NoteDate) as MinNoteDate,
	max(NoteDate) as MaxNoteDate
	into #notecodes
FROM
	dbo.tagnet_AppointmentSPN_OrderNotes onn
left join
	(
		select notecode,notedescription
		from dbo.tagnet_AppointmentSPN_OrderNoteCodes
		group by notecode,notedescription
	)onnd
	on onn.NoteCode=onnd.NoteCode
where NoteDate between '2025-06-01' and '2025-08-31'
group by 	PartnerPrimaryOrderID,
	onn.NoteCode,onnd.notedescription;
	*/

 
		
DROP TABLE IF EXISTS dbo.FCT_ORDERS

select *
INTO dbo.FCT_ORDERS
from 
(
	select 
		
		CASE
			WHEN Ref.Reference Is NULL THEN Headers.ShipperName
			ELSE Ref.Reference
		END [Customer], 
		partners.Partnername [Customer Name],
			headers.shippername [Shipper],
		o.PartnerPrimaryOrderID,
		o.OrderStatus,
		nc.MinNoteDate as [Scheduled], -- when this column is null then it is unscheduled
		case nc.notecode 
			when 'SI' then 'Scheduled via IVR'
			when 'SO' then 'Scheduled Online'
			when 'SI' then 'Scheduled Others'
		End as [Schedule Method],
		ncu.notedescription as [Unscheduled Reason],
		case when ncu.notecode in ('AC','BP','CC','CI','CP','OH','QP','RA','ST','TS','UP','WD','WI','DW') then 1 else 0 end as 'Uncontrollable Reason',
		case when ncu.notecode in ('DA','DF','DR','OS','NR','TB','WS') then 1 else 0 end as 'Controllable Reason',
		Coalesce(ncfcp.c,0) [FCP Contact],
		Coalesce(ncconsignee.c,0) [Consignee Contact],
		Coalesce(ncsched.c,0) [Scheduling Contact],
		Row_number () OVER(partition by o.PartnerPrimaryOrderID order by nc.MinNoteDate desc ) r
	
	from dbo.tagnet_AppointmentSPN_orders o
	INNER JOIN dbo.tagnet_appointmentSPN_partners partners 
		ON o.partnerid = partners.partnerid
	INNER JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers 
		ON o.partnerprimaryorderid = headers.partnerprimaryorderid
	left join dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences ref 
		ON o.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID
		and ref.ReferenceType = 'TG'
	left join #notecodes nc
		on o.PartnerPrimaryOrderID=nc.PartnerPrimaryOrderID
		and nc.NoteCode IN ('SO', 'S1', 'SI')
	left join 
	(
		select *
		from 
		(
			select PartnerPrimaryOrderID,notecode,notedescription,row_number()over(partition by PartnerPrimaryOrderID order by MaxNoteDate desc ) r
			from #notecodes nc
			where nc.NoteCode  IN ('AC','BP','CC','CI','CP','OH','QP','RA','ST','TS','UP','WD','WI','DW','DA','DF','DR','OS','NR','TB','WS')
		) nc
		where nc.r=1 
	)ncu
	on o.PartnerPrimaryOrderID=ncu.PartnerPrimaryOrderID
	left join 
	(
			select PartnerPrimaryOrderID,count(*) c,max(maxnotedate) maxnotedate 
			from #notecodes nc
			where nc.NoteCode  IN ('3F','MF','1F','2F')
			group by PartnerPrimaryOrderID
	)ncfcp
	on o.PartnerPrimaryOrderID=ncfcp.PartnerPrimaryOrderID
	left join 
	(
			select PartnerPrimaryOrderID,count(*) c,max(maxnotedate) maxnotedate 
			from #notecodes nc
			where nc.NoteCode  IN ('3C','MC','1C','2C')
			group by PartnerPrimaryOrderID
	)ncconsignee
	on o.PartnerPrimaryOrderID=ncconsignee.PartnerPrimaryOrderID
	left join 
	(
			select PartnerPrimaryOrderID,count(*) c,max(maxnotedate) maxnotedate 
			from #notecodes nc
			where nc.NoteCode  IN ('MT','2T','1T','3T')
			group by PartnerPrimaryOrderID 
	)ncsched
	on o.PartnerPrimaryOrderID=ncsched.PartnerPrimaryOrderID
	where headers.DateAdded between '2025-07-01' and '2025-07-24'
	and o.JobType='Delivery'
) x 
where r=1; 


--order by o.PartnerPrimaryOrderID

DROP TABLE IF EXISTS dbo.FCT_beforeschedulecontact;

 

select o.PartnerPrimaryOrderID,max(ncschedContact.notedate) ContactBeforeSchedule
into dbo.FCT_beforeschedulecontact
from dbo.FCT_ORDERS o
inner join  dbo.tagnet_AppointmentSPN_OrderNotes ncschedContact
on o.PartnerPrimaryOrderID=ncschedContact.PartnerPrimaryOrderID
and  ncschedContact.NoteCode  IN ('3F','MF','1F','2F','3C','MC','1C','2C','MT','2T','1T','3T')
and ncschedContact.NoteDate<coalescE(o.Scheduled,'1900-01-01')
group by o.PartnerPrimaryOrderID



/*

select notecode,notedescription
from dbo.tagnet_AppointmentSPN_OrderNoteCodes
where notecode in ('AC','BP','CC','CI','CP','OH','QP','RA','ST','TS','UP','WD','WI','DW','DA','DF','DR','OS','NR','TB','WS')
--where notedescription like '%schedule%'
group by notecode,notedescription
order by 1 



select distinct notecode, notedescription from tagnet_AppointmentSPN_OrderNoteCodes
		Where notecode IN('1C','2C','3C','MC', 'SI', 'SO','1T','2T','3T','MT','1F','2F','3F','MF', '1L', '2L', '3L', 'ML', '_1', '_2', '_3', '_4', '*1', '*2', '*3', '*4')
		order by 2
*/
 
 
select *
from dbo.FCT_ORDERS O
left join dbo.FCT_beforeschedulecontact bsc
on o.PartnerPrimaryOrderID=bsc.PartnerPrimaryOrderID
 
 select [customer name], count(*) [Total Orders], 
sum(case when [Scheduled] is not null then 1 else 0 end) [TotalScheduled],
sum(case when [Scheduled] is null then 1 else 0 end) [TotalScheduled],
(cast(sum(case when [Scheduled] is not null then 1 else 0 end) as decimal(5,0))/count(*))*100 [Scheduled Percentage],
(cast(sum(case when [Scheduled] is null then 1 else 0 end)as decimal(5,0))/count(*))*100 [Not Scheduled Percentage]
from dbo.FCT_ORDERS O
left join dbo.FCT_beforeschedulecontact bsc 
on o.PartnerPrimaryOrderID=bsc.PartnerPrimaryOrderID
group by [customer name]


select [customer name], [OrderStatus],count(*) [Total Orders], 
sum([Controllable Reason]) [Controllable Issues],
sum([Uncontrollable Reason]) [Uncontrollable Issues]
from dbo.FCT_ORDERS O
where orderstatus not in ('Order Created','Delivery Date Scheduled','Delivered and Approved')
group by [customer name],[OrderStatus]


select [customer name], o.OrderStatus, count(*) [Total Orders]
from dbo.FCT_ORDERS O
left join dbo.FCT_beforeschedulecontact bsc 
on o.PartnerPrimaryOrderID=bsc.PartnerPrimaryOrderID
group by [customer name],o.orderstatus
order by 1 

 

SELECT [customer name],DATEDIFF(DAY,  bsc.ContactBeforeSchedule,[scheduled]) AS DaysDifferenceFromContactToSChedule,count(*)
from dbo.FCT_ORDERS O
left join dbo.FCT_beforeschedulecontact bsc 
on o.PartnerPrimaryOrderID=bsc.PartnerPrimaryOrderID
group by [customer name],DATEDIFF(DAY,  bsc.ContactBeforeSchedule,[scheduled])
order by 1 

 



with ScheduleBase as 
(
select [customer name], case when [scheduled] is not null then 'True' else 'False' end [Scheduled Status],count(*) [Total Orders]
from dbo.FCT_ORDERS O
--where orderstatus not in ('Order Created')
group by [customer name],case when [scheduled] is not null then 'True' else 'False' end
)
select a.[Customer Name],a.[total orders]  as [Scheduled Orders] ,b.[total orders]  as [Not Scheduled Orders] ,a.[total orders] +b.[total orders]  as [Total Orders],
(cast(a.[total orders] as numeric)/(coalesce(a.[total orders],0)+coalesce(b.[total orders],0)))*100
from ScheduleBase a
left join ScheduleBase b
on a.[customer name]=b.[customer name]
and b.[Scheduled Status]='False'
where a.[Scheduled Status]='True'
order by 5