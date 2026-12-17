WITH base AS (
SELECT
    [service provider],
    [Zone],
    [PRO Number],
    [NR],
    CAST(DATEDIFF(DAY, [RE Date], [Scheduled for]) * 1.0 AS DECIMAL (10,2)) AS RE_to_Sch,
    CAST(DATEDIFF(DAY, [Scheduled for], [Delivered]) * 1.0 AS DECIMAL (10,2)) AS Sch_to_Del,
    [FCP Transit] AS FM_Transit
FROM dbo.FCT_DELIVERIES_AND_APPROVED
WHERE [service level] = 'Unattended'
    AND cast(Delivered as date) 
        between   DATEADD(DAY, -((DATEPART(WEEKDAY, GETDATE()) % 7) + 6), CAST(GETDATE() AS DATE)) 
        and DATEADD(DAY, -(DATEPART(WEEKDAY, GETDATE()) % 7), CAST(GETDATE() AS DATE)) 
        AND [Controllable]=1
)
,
agg AS (
SELECT
    [service provider],
    COUNT(*) AS Deliveries,
    AVG(RE_to_Sch) AS RE_to_Sch,
    AVG(Sch_to_Del) AS Sch_to_Del,
    AVG(FM_Transit) AS FM_Transit,
    SUM(CASE WHEN NR = 1 THEN 1 ELSE 0 END) AS NR_Count
FROM base
GROUP BY [service provider]
), Zone_agg AS (
SELECT
    [service provider],
    [Zone],

    COUNT(*) AS Deliveries,
    CAST(AVG(isnull(RE_to_Sch, 0)) AS decimal(5,2)) AS RE_to_Sch,
    CAST(AVG(isnull(Sch_to_Del, 0)) AS decimal(5,2)) AS Sch_to_Del,
    AVG(isnull(FM_Transit, 0)) AS FM_Transit,

    SUM(CASE WHEN NR = 1 THEN 1 ELSE 0 END) AS NR_Count
FROM base
GROUP BY [service provider], [Zone]
)
SELECT
    AGG.[service provider],

    AGG.Deliveries AS Deliveries,
    CAST(AGG.RE_to_Sch as DEcimal(15,2)) AS RE_to_Sch ,
    CAST(AGG.Sch_to_Del as DEcimal(15,2)) AS Sch_to_Del ,
    CAST(AGG.FM_Transit as DEcimal(15,2)) AS FM_Transit ,

    AGG.NR_Count AS NR,
    CAST((AGG.NR_Count * 1.0 / AGG.Deliveries)*100 as DEcimal(15,0)) AS NR_Percentage,

    -- Zone A
    ISNULL(A.FM_Transit, 0) AS A_FM,
    ISNULL(A.Sch_to_Del, 0)  AS A_SchDel,
    ISNULL(A.Deliveries, 0) AS A_Vol,

    -- Zone B
    ISNULL(B.FM_Transit, 0) AS B_FM,
    ISNULL(B.Sch_to_Del, 0) AS B_SchDel,
    ISNULL(B.Deliveries, 0) AS B_Vol,

    -- zone C
    ISNULL(C.FM_Transit, 0) AS C_FM,
    ISNULL(C.Sch_to_Del, 0) AS C_SchDel,
    ISNULL(C.Deliveries, 0) AS C_Vol,
    -- zone D
    ISNULL(D.FM_Transit, 0) AS D_FM,
    ISNULL(D.Sch_to_Del, 0) AS D_SchDel,
    ISNULL(D.Deliveries, 0)  AS D_Vol,
    -- zone E
    ISNULL(E.FM_Transit, 0) AS E_FM,
    ISNULL(E.Sch_to_Del, 0) AS E_SchDel,
    ISNULL(E.Deliveries, 0) AS E_Vol,
    -- zone F
    ISNULL(F.FM_Transit, 0) AS F_FM,
    ISNULL(F.Sch_to_Del, 0) AS F_SchDel,
    ISNULL(F.Deliveries, 0) AS F_Vol,
    -- zone G
    ISNULL(G.FM_Transit, 0) AS G_FM,
    ISNULL(G.Sch_to_Del, 0) AS G_SchDel,
    ISNULL(G.Deliveries, 0) AS G_Vol,
    -- zone O
    ISNULL(O.FM_Transit, 0) AS O_FM,
    ISNULL(O.Sch_to_Del, 0) AS O_SchDel,
    ISNULL(O.Deliveries, 0) AS O_Vol,
    -- zone YY
    ISNULL(YY.FM_Transit, 0) AS YY_FM,
    ISNULL(YY.Sch_to_Del, 0) AS YY_SchDel,
    ISNULL(YY.Deliveries, 0) AS YY_Vol,
    -- zone ZZ
    ISNULL(ZZ.FM_Transit, 0) AS ZZ_FM,
    ISNULL(ZZ.Sch_to_Del, 0) AS ZZ_SchDel,
    ISNULL(ZZ.Deliveries, 0) AS ZZ_Vol
FROM agg
LEft join Zone_agg A 
	on agg.[service provider]=A.[service provider]
	and A.[Zone]='A'
LEft join Zone_agg B 
	on agg.[service provider]=B.[service provider]
	and B.[Zone]='B'
LEft join Zone_agg C 
	on agg.[service provider]=C.[service provider]
	and C.[Zone]='C'
LEft join Zone_agg D 
	on agg.[service provider]=D.[service provider]
	and D.[Zone]='D'
LEft join Zone_agg E 
	on agg.[service provider]=E.[service provider]
	and E.[Zone]='E'
LEft join Zone_agg F 
	on agg.[service provider]=F.[service provider]
	and F.[Zone]='F'
LEft join Zone_agg G 
	on agg.[service provider]=G.[service provider]
	and G.[Zone]='G'
LEft join Zone_agg O 
	on agg.[service provider]=O.[service provider]
	and O.[Zone]='O'
LEft join Zone_agg YY 
	on agg.[service provider]=YY.[service provider]
	and YY.[Zone]='YY'
LEft join Zone_agg ZZ
	on agg.[service provider]=ZZ.[service provider]
	and ZZ.[Zone]='ZZ'

UNION ALL

-- TOTAL row
SELECT
    ' Total',
    COUNT(*),
    CAST(AVG(RE_to_Sch) as DEcimal(15,2)),
    CAST(AVG(Sch_to_Del) as DEcimal(15,2)),
    CAST(AVG(FM_Transit) as DEcimal(15,2)),
    SUM(CASE WHEN NR = 1 THEN 1 ELSE 0 END),
    CAST(SUM(CASE WHEN NR = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) as DEcimal(15,2)),
    AVG(CASE WHEN Zone = 'A' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'A' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'A' THEN 1 END),
    AVG(CASE WHEN Zone = 'B' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'B' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'B' THEN 1 END),
    AVG(CASE WHEN Zone = 'C' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'C' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'C' THEN 1 else 0 END),
    AVG(CASE WHEN Zone = 'D' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'D' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'D' THEN 1 else 0 END),
    AVG(CASE WHEN Zone = 'E' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'E' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'E' THEN 1 else 0 END),
    AVG(CASE WHEN Zone = 'F' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'F' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'F' THEN 1 else 0 END),
    AVG(CASE WHEN Zone = 'G' THEN FM_Transit END),
    AVG(CASE WHEN Zone = 'G' THEN Sch_to_Del END),
    SUM(CASE WHEN Zone = 'G' THEN 1 else 0 END),
    AVG(CASE WHEN Zone = 'O' THEN FM_Transit END) AS O_FM,
    AVG(CASE WHEN Zone = 'O' THEN Sch_to_Del END) AS O_SchDel,
    SUM(CASE WHEN Zone = 'O' THEN 1 else 0 END) AS O_Vol,
    AVG(CASE WHEN Zone = 'YY' THEN FM_Transit END) AS YY_FM,
    AVG(CASE WHEN Zone = 'YY' THEN Sch_to_Del END) AS YY_SchDel,
    SUM(CASE WHEN Zone = 'YY' THEN 1 else 0 END) AS YY_Vol,
    AVG(CASE WHEN Zone = 'ZZ' THEN FM_Transit END) AS ZZ_FM,
    AVG(CASE WHEN Zone = 'ZZ' THEN Sch_to_Del END) AS ZZ_SchDel,
    SUM(CASE WHEN Zone = 'ZZ' THEN 1 else 0 END) AS ZZ_Vol
FROM BASE
orDER BY 1;

 