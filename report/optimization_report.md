# SQL Server Performance Optimization Report

## Overview

This report documents the performance optimization of a **SalesDB** database containing:
- 10,000 customers
- 500 products
- 500,000 orders
- 1,000,000 order items

All queries were benchmarked using `SET STATISTICS TIME ON`, `SET STATISTICS IO ON`, and `DBCC DROPCLEANBUFFERS` + `DBCC FREEPROCCACHE` before each query to ensure cold-cache accuracy.

---

## Problem Statement

The database had **no indexes** beyond primary keys. As the dataset grew, four critical queries degraded significantly — causing full table scans across millions of rows and unacceptable response times in the application layer.

---

## Before & After Results (Cold Cache)

| Query | Before | After | Time Improvement | Logical Reads Before | Logical Reads After | Reads Improvement |
|-------|--------|-------|-----------------|---------------------|---------------------|-------------------|
| Q1 — Customer order lookup | 158ms | 30ms | **81%** | 3,923 | 4 | **99.9%** |
| Q2 — Order details JOIN | 446ms | 305ms | **31.6%** | 12,292 | 3,997 | **67.5%** |
| Q3 — Revenue report | 1,089ms | 890ms | **18.3%** | 8,292 | 7,900 | **4.7%** |
| Q4 — Status summary | 347ms | 213ms | **38.6%** | 3,923 | 3,241 | **17.4%** |

---

## Root Cause Analysis

### Query 1 — Customer Order Lookup
**Problem:** `WHERE CustomerId = ?` with no index forced SQL Server to scan all 500,000 rows in the Orders table on every request.

**Execution plan before:** `Table Scan` → 3,923 logical reads
**Execution plan after:** `Index Seek` → 4 logical reads (**99.9% reduction**)

This is the standout result — a single covering index reduced I/O by 99.9%, from 3,923 page reads down to just 4.

**Fix:**
```sql
CREATE NONCLUSTERED INDEX IX_Orders_CustomerId
    ON dbo.Orders (CustomerId)
    INCLUDE (Status, TotalAmount, CreatedAt, UpdatedAt);
```

---

### Query 2 — Order Details JOIN
**Problem:** Joining Orders → Customers → OrderItems → Products with no indexes on foreign keys. SQL Server chose hash joins over all four tables.

**Logical reads before:** 12,292
**Logical reads after:** 3,997 (**67.5% reduction**)

**Fix:**
```sql
CREATE NONCLUSTERED INDEX IX_Orders_Status_CreatedAt
    ON dbo.Orders (Status, CreatedAt DESC)
    INCLUDE (CustomerId, TotalAmount);

CREATE NONCLUSTERED INDEX IX_OrderItems_OrderId
    ON dbo.OrderItems (OrderId)
    INCLUDE (ProductId, Quantity, UnitPrice);
```

---

### Query 3 — Revenue Report
**Problem:** GROUP BY Country and Category required aggregating across all delivered orders with no index support.

**Logical reads before:** 8,292
**Logical reads after:** 7,900 (**4.7% reduction**)

> This query aggregates nearly the entire dataset regardless of indexes. For production use, a materialized view or pre-aggregated summary table would be the next optimization step.

**Fix:**
```sql
CREATE NONCLUSTERED INDEX IX_Customers_Country
    ON dbo.Customers (Country)
    INCLUDE (FullName, Email);

CREATE NONCLUSTERED INDEX IX_Products_Category
    ON dbo.Products (Category)
    INCLUDE (ProductName, Price);
```

---

### Query 4 — Status Summary
**Problem:** `GROUP BY Status` with no index forced a full scan of 500,000 Orders rows.

**Before:** 347ms, 3,923 logical reads
**After:** 213ms, 3,241 logical reads (**38.6% time, 17.4% reads reduction**)

**Fix:** The composite `IX_Orders_Status_CreatedAt` index partially covered this query — SQL Server resolved part of the aggregate from index pages.

---

## Indexes Created

| Index | Table | Columns | Type |
|-------|-------|---------|------|
| IX_Orders_CustomerId | Orders | CustomerId | Nonclustered covering |
| IX_Orders_Status_CreatedAt | Orders | Status, CreatedAt | Nonclustered composite |
| IX_Orders_CreatedAt | Orders | CreatedAt | Nonclustered |
| IX_OrderItems_OrderId | OrderItems | OrderId | Nonclustered covering |
| IX_OrderItems_ProductId | OrderItems | ProductId | Nonclustered covering |
| IX_Customers_Country | Customers | Country | Nonclustered covering |
| IX_Customers_Email | Customers | Email | Unique nonclustered |
| IX_Products_Category | Products | Category | Nonclustered covering |

---

## Key Techniques Used

**1. Covering Indexes**
Added frequently queried columns to the `INCLUDE` clause to avoid key lookups. Q1 logical reads dropped from 3,923 → 4 — SQL Server satisfied the entire query from the index without touching the base table.

**2. Composite Indexes**
Matched index column order to query `WHERE` clause conditions. `(Status, CreatedAt)` matches `WHERE Status = ? AND CreatedAt >= ?` exactly — both conditions use the index efficiently.

**3. Statistics Update**
After bulk data insert, ran `UPDATE STATISTICS` on all tables to ensure SQL Server's cardinality estimator had accurate row count estimates.

**4. Fair Benchmarking**
Used `DBCC DROPCLEANBUFFERS` and `DBCC FREEPROCCACHE` before each query to simulate cold cache — preventing buffer pool warmup from skewing results between runs.

**5. Execution Plan Analysis**
Used SSMS Actual Execution Plan (Ctrl+M) to visually confirm the transition from `Table Scan` to `Index Seek` after optimization.

**6. Missing Index DMVs**
Queried `sys.dm_db_missing_index_details` to validate index choices against SQL Server's own recommendations.

---

## Conclusion

The most impactful result was **Query 1** — logical reads dropped from **3,923 → 4** (99.9% reduction) with a single covering index. This demonstrates how a well-designed index can eliminate virtually all I/O for a common lookup query.

For Q3 (revenue report), the minimal improvement highlights an important real-world lesson: when a query must aggregate the entire dataset, indexing alone is insufficient. The next step would be a **materialized/indexed view** or a **summary table** updated on a schedule — a common pattern in data warehouse and reporting scenarios.
