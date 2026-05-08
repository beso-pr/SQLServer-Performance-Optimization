-- ============================================================
-- 01_setup.sql
-- Creates the demo database, tables, and populates with
-- large dataset to demonstrate real performance differences.
-- ============================================================

USE master;
GO

IF EXISTS (SELECT name FROM sys.databases WHERE name = 'SalesDB')
    DROP DATABASE SalesDB;
GO

CREATE DATABASE SalesDB;
GO

USE SalesDB;
GO

-- ── Tables ────────────────────────────────────────────────────────────────────

CREATE TABLE Customers (
    CustomerId   INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    FullName     NVARCHAR(100) NOT NULL,
    Email        NVARCHAR(150) NOT NULL,
    Country      NVARCHAR(60)  NOT NULL,
    CreatedAt    DATETIME2     NOT NULL DEFAULT GETUTCDATE()
);

CREATE TABLE Products (
    ProductId    INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    ProductName  NVARCHAR(150) NOT NULL,
    Category     NVARCHAR(60)  NOT NULL,
    Price        DECIMAL(18,2) NOT NULL,
    Stock        INT           NOT NULL DEFAULT 0
);

CREATE TABLE Orders (
    OrderId      INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    CustomerId   INT           NOT NULL REFERENCES Customers(CustomerId),
    Status       NVARCHAR(20)  NOT NULL DEFAULT 'Pending',
    TotalAmount  DECIMAL(18,2) NOT NULL,
    CreatedAt    DATETIME2     NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt    DATETIME2     NULL
);

CREATE TABLE OrderItems (
    OrderItemId  INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    OrderId      INT           NOT NULL REFERENCES Orders(OrderId),
    ProductId    INT           NOT NULL REFERENCES Products(ProductId),
    Quantity     INT           NOT NULL,
    UnitPrice    DECIMAL(18,2) NOT NULL
);

-- ── Seed Data ─────────────────────────────────────────────────────────────────
-- Populate with large dataset to simulate real production load

-- 10,000 Customers
;WITH Numbers AS (
    SELECT TOP 10000 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
    FROM sys.objects a CROSS JOIN sys.objects b
)
INSERT INTO Customers (FullName, Email, Country, CreatedAt)
SELECT
    CONCAT('Customer_', N),
    CONCAT('customer', N, '@example.com'),
    CASE N % 5
        WHEN 0 THEN 'USA'
        WHEN 1 THEN 'UK'
        WHEN 2 THEN 'Germany'
        WHEN 3 THEN 'France'
        ELSE 'Canada'
    END,
    DATEADD(DAY, -(N % 730), GETUTCDATE())
FROM Numbers;

-- 500 Products across 5 categories
;WITH Numbers AS (
    SELECT TOP 500 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
    FROM sys.objects a CROSS JOIN sys.objects b
)
INSERT INTO Products (ProductName, Category, Price, Stock)
SELECT
    CONCAT('Product_', N),
    CASE N % 5
        WHEN 0 THEN 'Electronics'
        WHEN 1 THEN 'Clothing'
        WHEN 2 THEN 'Books'
        WHEN 3 THEN 'Sports'
        ELSE 'Home'
    END,
    ROUND(RAND(CHECKSUM(NEWID())) * 1000 + 10, 2),
    ABS(CHECKSUM(NEWID())) % 500
FROM Numbers;

-- 500,000 Orders
;WITH Numbers AS (
    SELECT TOP 500000 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
    FROM sys.objects a CROSS JOIN sys.objects b CROSS JOIN sys.objects c
)
INSERT INTO Orders (CustomerId, Status, TotalAmount, CreatedAt)
SELECT
    (N % 10000) + 1,
    CASE N % 6
        WHEN 0 THEN 'Pending'
        WHEN 1 THEN 'Confirmed'
        WHEN 2 THEN 'Processing'
        WHEN 3 THEN 'Shipped'
        WHEN 4 THEN 'Delivered'
        ELSE 'Cancelled'
    END,
    ROUND(RAND(CHECKSUM(NEWID())) * 2000 + 10, 2),
    DATEADD(DAY, -(N % 730), GETUTCDATE())
FROM Numbers;

-- 1,000,000 Order Items (2 per order on average)
;WITH Numbers AS (
    SELECT TOP 1000000 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
    FROM sys.objects a CROSS JOIN sys.objects b CROSS JOIN sys.objects c
)
INSERT INTO OrderItems (OrderId, ProductId, Quantity, UnitPrice)
SELECT
    (N % 500000) + 1,
    (N % 500) + 1,
    (N % 5) + 1,
    ROUND(RAND(CHECKSUM(NEWID())) * 500 + 5, 2)
FROM Numbers;

PRINT 'Setup complete.';
PRINT 'Customers: 10,000';
PRINT 'Products:  500';
PRINT 'Orders:    500,000';
PRINT 'OrderItems: 1,000,000';
GO
