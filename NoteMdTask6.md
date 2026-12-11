## Task 6 — Reading the Execution Plan

### Expected Execution Plan

Before running the query, I expected SQL Server to use:

- Clustered Index Scan or Index Seek to retrieve invoices.
- Clustered Index Seek to retrieve student information.
- Nested Loops or Hash Match to join the two tables.
- Compute Scalar to calculate Remaining and Urgency.
- Sort to order invoices by Remaining in descending order.
- Top to return only 15 rows.

### Actual Execution Plan

The actual execution plan contained:

1. **Clustered Index Scan:** Reads invoice records to evaluate the filtering conditions.
2. **Clustered Index Seek:** Retrieves student profiles using their primary key.
3. **Nested Loops:** Joins invoices with student profiles.
4. **Compute Scalar:** Calculates Remaining and Urgency.
5. **Sort:** Sorts the results by Remaining in descending order.
6. **Parallelism (Gather Streams):** Combines rows from parallel execution threads.
7. **Top:** Returns the first 15 rows.
8. **Select:** Returns the final result.

### Execution Statistics

| Metric | Actual Value |
|---|---:|
| Invoices Logical Reads | 11,007 |
| StudentProfiles Logical Reads | 189 |
| Invoices Physical Reads | 3 |
| StudentProfiles Physical Reads | 14 |
| CPU Time | 1,250 ms |
| Elapsed Time | 342,282 ms |
| Rows Returned | 15 |

### Sort Operator Properties

| Property | Value |
|---|---:|
| Estimated Number of Rows | 15 |
| Actual Number of Rows | 63 |
| Estimated Row Size | 53 Bytes |
| Estimated Operator Cost | 8.64448 |
| Estimated Cost Percentage | 51% |
| Actual Rebinds | 4 |
| Actual Rewinds | 0 |
| Used Memory | 33,312 KB |

### Analysis

The Sort operator received 63 rows while SQL Server estimated only 15 rows. This indicates a difference between the estimated and actual number of rows.

The Sort operator had the highest estimated cost percentage at 51%. The query needs this operation because Remaining is a calculated expression and the results must be sorted in descending order.

The invoice table had 11,007 logical reads, making it the main source of logical reads in this execution.

The Sort operator itself reported zero logical and physical reads because it processes rows received from previous operators rather than directly reading table pages.

SQL Server also suggested a missing index on finance.Invoices using DueAtUtc as the key column and including InvoiceNumber, StudentId, TotalAmount, and PaidAmount.

### Expected vs Actual

The expected plan included filtering, joining, calculating expressions, sorting, and returning the top 15 rows. The actual plan used these operations as expected.

The main difference was the row estimate: SQL Server estimated 15 rows for the Sort operator, but it actually processed 63 rows.