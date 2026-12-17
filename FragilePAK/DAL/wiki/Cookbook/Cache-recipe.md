1. Stored procedure in TAGNET (SQ001) under the caching schema

2. Sink table in TAGNET_REPORTING (SQ002) under the cache schema to support stored procedure from step 1

3. Data flow step in new or existing SSIS package.

4. SQL task preceding data flow step to truncate table.

5. SQL agent job scheduled to perform periodic cache refresh.

6. Configure SQL connection in tableau report to SQL002

7. Update data source to use sink table.