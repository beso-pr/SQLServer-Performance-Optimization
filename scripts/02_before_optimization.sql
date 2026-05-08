-- ============================================================
-- 02_before_optimization.sql
-- Slow queries BEFORE any optimization.
-- Cache is cleared before each query for fair benchmarking.
-- ============================================================

USE SalesDB;
GO

SET STATISTICS TIME ON;
SET STATISTICS IO ON;
GO

-- ── Query 1: Full Table Scan on Orders ───────────────────────────────────────

PRINT '== Query 1: Customer orders (no index) ==';

CHECKPOINT;
DBCC DROPCLEANBUFFERS;  -- clears buffer pool (forces disk reads)
DBCC FREEPROCCACHE;     -- clears execution plan cache
GO

SELECT
    o.OrderId,
    o.Status,
    o.TotalAmount,
    o.CreatedAt
FROM Orders o
WHERE o.CustomerId = 1234
ORDER BY o.CreatedAt DESC;
GO

-- ── Query 2: Unfiltered JOIN with no index ────────────────────────────────────

PRINT '== Query 2: Order details JOIN (no index) ==';

CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
GO

SELECT
    o.OrderId,
    c.FullName,
    c.Email,
    p.ProductName,
    p.Category,
    oi.Quantity,
    oi.UnitPrice,
    (oi.Quantity * oi.UnitPrice) AS LineTotal
FROM Orders o
JOIN Customers  c  ON c.CustomerId = o.CustomerId
JOIN OrderItems oi ON oi.OrderId   = o.OrderId
JOIN Products   p  ON p.ProductId  = oi.ProductId
WHERE o.Status = 'Pending'
  AND o.CreatedAt >= DATEADD(DAY, -30, GETUTCDATE());
GO

-- ── Query 3: Aggregation without index ────────────────────────────────────────

PRINT '== Query 3: Revenue report (no index) ==';

CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
GO

SELECT
    c.Country,
    p.Category,
    COUNT(DISTINCT o.OrderId)       AS TotalOrders,
    SUM(oi.Quantity)                AS TotalUnitsSold,
    SUM(oi.Quantity * oi.UnitPrice) AS TotalRevenue
FROM Orders o
JOIN Customers  c  ON c.CustomerId = o.CustomerId
JOIN OrderItems oi ON oi.OrderId   = o.OrderId
JOIN Products   p  ON p.ProductId  = oi.ProductId
WHERE o.Status = 'Delivered'
GROUP BY c.Country, p.Category
ORDER BY TotalRevenue DESC;
GO

-- ── Query 4: Status filter full scan ─────────────────────────────────────────

PRINT '== Query 4: Order status summary (no index) ==';

CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
GO

SELECT
    Status,
    COUNT(*)            AS OrderCount,
    SUM(TotalAmount)    AS TotalRevenue,
    AVG(TotalAmount)    AS AvgOrderValue
FROM Orders
GROUP BY Status
ORDER BY OrderCount DESC;
GO

SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
GO
