SELECT CASE WHEN OBJECT_ID('tempdb..#pool_probe') IS NULL THEN 'clean connection' ELSE 'LEFTOVER temp table from previous script' END AS status, @@SPID AS spid;
