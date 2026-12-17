 
SELECT
   *
FROM dbo.FCT_DELIVERIES_AND_APPROVED
WHERE [service level] = 'Unattended'
    AND cast(Delivered as date)>=DATEADD(DAY, -180, CAST(GETDATE() AS date));