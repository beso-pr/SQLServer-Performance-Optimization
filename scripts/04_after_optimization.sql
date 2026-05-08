-- ============================================================
-- 04_after_optimization.sql
-- The SAME queries from 02_before_optimization.sql, now running
-- against the indexed database.
-- Cache is cleared before each query for fair benchmarking.
-- ============================================================

USE SalesDB;
GO

SET STATISTICS TIME ON;
SET STATISTICS IO ON;
GO

-- ── Optimized Query 1: Customer orders ───────────────────────────────────────

PRINT '== Query 1: Customer orders (WITH index) ==';

CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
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

-- ── Optimized Query 2: Order details JOIN ────────────────────────────────────

PRINT '== Query 2: Order details JOIN (WITH index) ==';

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

-- ── Optimized Query 3: Revenue report ────────────────────────────────────────

PRINT '== Query 3: Revenue report (WITH index) ==';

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

-- ── Optimized Query 4: Status summary ────────────────────────────────────────

PRINT '== Query 4: Order status summary (WITH index) ==';

CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
GO

SELECT
    Status,
    COUNT(*)         AS OrderCount,
    SUM(TotalAmount) AS TotalRevenue,
    AVG(TotalAmount) AS AvgOrderValue
FROM Orders
GROUP BY Status
ORDER BY OrderCount DESC;
GO

SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
GO
