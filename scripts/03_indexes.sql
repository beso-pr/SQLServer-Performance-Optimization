-- ============================================================
-- 03_indexes.sql
-- All indexes and optimizations applied to SalesDB.
-- Run this AFTER 02_before_optimization.sql to apply fixes.
-- ============================================================

USE SalesDB;
GO

PRINT 'Applying indexes and optimizations...';

-- ── Orders Indexes ────────────────────────────────────────────────────────────

-- IX_Orders_CustomerId: speeds up customer order lookups (Query 1)
-- Reduces scan from 500,000 rows → direct seek to customer rows
CREATE NONCLUSTERED INDEX IX_Orders_CustomerId
    ON dbo.Orders (CustomerId)
    INCLUDE (Status, TotalAmount, CreatedAt, UpdatedAt);
GO

-- IX_Orders_Status_CreatedAt: covers status + date range filters (Query 2)
-- Composite index matches WHERE Status = ? AND CreatedAt >= ?
CREATE NONCLUSTERED INDEX IX_Orders_Status_CreatedAt
    ON dbo.Orders (Status, CreatedAt DESC)
    INCLUDE (CustomerId, TotalAmount);
GO

-- IX_Orders_CreatedAt: covers date-only range scans
CREATE NONCLUSTERED INDEX IX_Orders_CreatedAt
    ON dbo.Orders (CreatedAt DESC)
    INCLUDE (CustomerId, Status, TotalAmount);
GO

-- ── OrderItems Indexes ────────────────────────────────────────────────────────

-- IX_OrderItems_OrderId: speeds up JOIN from Orders → OrderItems
-- Without this, every order lookup triggers a full OrderItems scan
CREATE NONCLUSTERED INDEX IX_OrderItems_OrderId
    ON dbo.OrderItems (OrderId)
    INCLUDE (ProductId, Quantity, UnitPrice);
GO

-- IX_OrderItems_ProductId: speeds up JOIN from Products → OrderItems
CREATE NONCLUSTERED INDEX IX_OrderItems_ProductId
    ON dbo.OrderItems (ProductId)
    INCLUDE (OrderId, Quantity, UnitPrice);
GO

-- ── Customers Indexes ─────────────────────────────────────────────────────────

-- IX_Customers_Country: covers GROUP BY Country in revenue report (Query 3)
CREATE NONCLUSTERED INDEX IX_Customers_Country
    ON dbo.Customers (Country)
    INCLUDE (FullName, Email);
GO

-- IX_Customers_Email: unique email lookups (login / search)
CREATE UNIQUE NONCLUSTERED INDEX IX_Customers_Email
    ON dbo.Customers (Email);
GO

-- ── Products Indexes ──────────────────────────────────────────────────────────

-- IX_Products_Category: covers GROUP BY Category in revenue report (Query 3)
CREATE NONCLUSTERED INDEX IX_Products_Category
    ON dbo.Products (Category)
    INCLUDE (ProductName, Price, Stock);
GO

-- ── Update Statistics ─────────────────────────────────────────────────────────
-- Force SQL Server to update cardinality estimates after bulk insert

UPDATE STATISTICS dbo.Orders;
UPDATE STATISTICS dbo.OrderItems;
UPDATE STATISTICS dbo.Customers;
UPDATE STATISTICS dbo.Products;
GO

PRINT 'All indexes created and statistics updated.';
PRINT '';
PRINT 'Indexes created:';
PRINT '  Orders:     IX_Orders_CustomerId, IX_Orders_Status_CreatedAt, IX_Orders_CreatedAt';
PRINT '  OrderItems: IX_OrderItems_OrderId, IX_OrderItems_ProductId';
PRINT '  Customers:  IX_Customers_Country, IX_Customers_Email';
PRINT '  Products:   IX_Products_Category';
GO
