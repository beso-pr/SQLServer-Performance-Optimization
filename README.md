# SQL Server Performance Optimization & Query Tuning

A hands-on demonstration of diagnosing and resolving real-world SQL Server performance bottlenecks on a large dataset — benchmarked with cold cache using `DBCC DROPCLEANBUFFERS` for accurate results.

## Preview
![Before vs After](screenshots/before_after.png)

## Results — Real Benchmark Numbers (Cold Cache)

| Query | Before | After | Time Improvement | Logical Reads Before | Logical Reads After | Reads Improvement |
|-------|--------|-------|-----------------|---------------------|---------------------|-------------------|
| Customer order lookup | 158ms | 30ms | **81%** | 3,923 | 4 | **99.9%** |
| Order details JOIN | 446ms | 305ms | **31.6%** | 12,292 | 3,997 | **67.5%** |
| Revenue report | 1,089ms | 890ms | **18.3%** | 8,292 | 7,900 | **4.7%** |
| Status summary | 347ms | 213ms | **38.6%** | 3,923 | 3,241 | **17.4%** |

> Benchmarked using `SET STATISTICS TIME ON`, `SET STATISTICS IO ON`, and `DBCC DROPCLEANBUFFERS` before each query on SQL Server with 1.5M rows.

## Dataset
- 10,000 Customers
- 500 Products
- 500,000 Orders
- 1,000,000 Order Items

## Project Structure
```
SQLOptimization/
├── scripts/
│   ├── 01_setup.sql               # Creates DB, tables, and seeds 1.5M rows (~10 sec)
│   ├── 02_before_optimization.sql # Slow queries with cold cache clearing
│   ├── 03_indexes.sql             # All indexes and optimizations
│   ├── 04_after_optimization.sql  # Same queries with cold cache clearing
│   └── 05_execution_plans.sql     # Diagnostic and analysis queries
├── report/
│   └── optimization_report.md     # Full before/after analysis
└── screenshots/
    └── before_after.png           # Execution plan comparison (Table Scan vs Index Seek)
```

## Key Techniques Applied
- **Covering indexes** — INCLUDE clause eliminates key lookups (3,923 → 4 logical reads on Q1)
- **Composite indexes** — column order matched to WHERE clause
- **Foreign key indexes** — eliminates full scans on JOIN columns
- **Statistics update** — accurate cardinality estimates after bulk insert
- **Execution plan analysis** — identified Table Scans and Hash Joins
- **Missing index DMVs** — used SQL Server's own recommendations
- **Fair benchmarking** — `DBCC DROPCLEANBUFFERS` + `DBCC FREEPROCCACHE` before each query

## Setup & Reproduction

> **Requirements:** SQL Server 2019+, SSMS

1. Run `scripts/01_setup.sql` to create the database and seed data (~10-30 seconds depending on hardware)
2. Run `scripts/02_before_optimization.sql` and note the execution times
3. Run `scripts/03_indexes.sql` to apply all optimizations (~10-30 seconds depending on hardware)
4. Run `scripts/04_after_optimization.sql` and compare the times
5. Run `scripts/05_execution_plans.sql` to inspect index usage and missing indexes

Full analysis in [`report/optimization_report.md`](report/optimization_report.md)
