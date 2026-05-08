-- ============================================================
-- 05_execution_plans.sql
-- Execution plan analysis and diagnostic queries.
-- Use these to identify bottlenecks and verify index usage.
-- ============================================================

USE SalesDB;
GO

-- ── 1. Check index usage across all tables ────────────────────────────────────
-- Shows which indexes are being used and how often.
-- Look for indexes with 0 seeks/scans — they may be unused overhead.

SELECT
    OBJECT_NAME(i.object_id)        AS TableName,
    i.name                          AS IndexName,
    i.type_desc                     AS IndexType,
    ius.user_seeks                  AS Seeks,
    ius.user_scans                  AS Scans,
    ius.user_lookups                AS Lookups,
    ius.user_updates                AS Updates,
    ius.last_user_seek              AS LastSeek,
    ius.last_user_scan              AS LastScan
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats ius
    ON ius.object_id = i.object_id
    AND ius.index_id = i.index_id
    AND ius.database_id = DB_ID()
WHERE OBJECT_NAME(i.object_id) IN ('Orders', 'OrderItems', 'Customers', 'Products')
  AND i.type > 0   -- exclude heaps
ORDER BY TableName, IndexName;
GO

-- ── 2. Find missing indexes suggested by SQL Server ───────────────────────────
-- SQL Server tracks queries that would have benefited from an index.
-- High impact_measure = high priority to create.

SELECT TOP 20
    ROUND(migs.avg_total_user_cost *
          migs.avg_user_impact *
          (migs.user_seeks + migs.user_scans), 0) AS ImpactMeasure,
    migs.avg_user_impact                          AS AvgImpactPct,
    mid.statement                                 AS TableName,
    mid.equality_columns,
    mid.inequality_columns,
    mid.included_columns
FROM sys.dm_db_missing_index_group_stats migs
JOIN sys.dm_db_missing_index_groups      mig  ON mig.index_group_handle  = migs.group_handle
JOIN sys.dm_db_missing_index_details     mid  ON mid.index_handle        = mig.index_handle
WHERE mid.database_id = DB_ID()
ORDER BY ImpactMeasure DESC;
GO

-- ── 3. Find top 10 slowest queries currently cached ──────────────────────────
-- Shows the most expensive queries by total CPU time.
-- Use this to identify which queries to optimize first.

SELECT TOP 10
    qs.total_elapsed_time / qs.execution_count / 1000 AS AvgDurationMs,
    qs.total_elapsed_time / 1000                      AS TotalDurationMs,
    qs.execution_count,
    qs.total_logical_reads / qs.execution_count       AS AvgLogicalReads,
    SUBSTRING(qt.text, (qs.statement_start_offset/2)+1,
        ((CASE qs.statement_end_offset
            WHEN -1 THEN DATALENGTH(qt.text)
            ELSE qs.statement_end_offset
          END - qs.statement_start_offset)/2)+1)      AS QueryText
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) qt
WHERE qt.dbid = DB_ID()
ORDER BY AvgDurationMs DESC;
GO

-- ── 4. Table size and row count overview ─────────────────────────────────────
-- Confirms the dataset size and index page usage.

SELECT
    t.name                                      AS TableName,
    p.rows                                      AS 'RowCount',
    SUM(a.total_pages) * 8 / 1024              AS TotalSizeMB,
    SUM(a.used_pages)  * 8 / 1024              AS UsedSizeMB
FROM sys.tables t
JOIN sys.indexes i       ON i.object_id = t.object_id
JOIN sys.partitions p    ON p.object_id = t.object_id AND p.index_id = i.index_id
JOIN sys.allocation_units a ON a.container_id = p.partition_id
WHERE t.name IN ('Orders', 'OrderItems', 'Customers', 'Products')
  AND i.index_id <= 1
GROUP BY t.name, p.rows
ORDER BY TotalSizeMB DESC;
GO

-- ── 5. Enable Actual Execution Plan for visual analysis ───────────────────────
-- Run this query in SSMS with "Include Actual Execution Plan" (Ctrl+M) enabled.
-- Look for: Table Scan (bad) vs Index Seek (good), thick arrows (large row estimates).

SET STATISTICS PROFILE ON;

SELECT
    o.OrderId,
    o.Status,
    o.TotalAmount,
    c.FullName,
    c.Country
FROM Orders o
JOIN Customers c ON c.CustomerId = o.CustomerId
WHERE o.Status = 'Pending'
  AND o.CreatedAt >= DATEADD(DAY, -30, GETUTCDATE())
ORDER BY o.TotalAmount DESC;

SET STATISTICS PROFILE OFF;
GO
