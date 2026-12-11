# Database Assignment 3 --- NOTES

Database: `LmsTrainingLab`\
Platform: Microsoft SQL Server 2025

## Task 6 --- Reading the Plan

The query returns the 15 overdue, partially paid invoices with the
largest remaining balances, together with each student's number and an
urgency label.

### Expected and observed operators

-   **Clustered Index Scan / invoice access:** SQL Server reads invoice
    rows and applies the payment and due-date filters. The predicates
    are not covered by a suitable selective access path in the observed
    plan, so many invoice rows are read.
-   **Nested Loops:** SQL Server uses each qualifying invoice row to
    find the matching student profile.
-   **Clustered Index Seek on `StudentProfiles`:** The matching student
    profile is looked up using the join key.
-   **Compute Scalar:** Calculates `Remaining` and the `Urgency`
    expression.
-   **Sort:** Orders the qualifying rows by the calculated remaining
    balance.
-   **Top:** Returns the first 15 rows after sorting.
-   **Parallelism operators:** Distribute and gather work across worker
    threads.

### Observed I/O and timing

The captured `STATISTICS IO` output showed:

  ----------------------------------------------------------------------------------------
  Object                           Scan count  Logical reads Physical reads     Read-ahead
                                                                                     reads
  ---------------------------- -------------- -------------- -------------- --------------
  `identity.StudentProfiles`                0            189             14            ---

  `finance.Invoices`                        5         11,007              3         10,462

  Worktable                               ---              0              0            363
  ----------------------------------------------------------------------------------------

The captured timing output reported approximately **1,250 ms CPU time**
and **342,282 ms elapsed time**. Elapsed time was much higher than CPU
time in this run; the measurements alone do not establish the exact
cause of that difference.

### Sort properties captured

The Sort operator showed an estimated row count of 15 and an actual row
count of 63 in the inspected properties. Its estimated cost percentage
was approximately 51%. The inspected Sort I/O properties showed zero
logical and physical reads. The estimated operator cost percentage is an
optimizer estimate, not a measurement of the percentage of actual
elapsed time.

## Task 7 --- Make It Faster

The purpose of these tests was to compare the original predicates with
SARGable alternatives and inspect the actual plans and logical reads
before and after.

  ----------------------------------------------------------------------------------
  Test                    Original pattern                 Rewritten pattern
  ----------------------- -------------------------------- -------------------------
  7.1                     `YEAR()` and `MONTH()` applied   Date range for March 2026
                          to `CreatedAtUtc`                

  7.2                     `DATEDIFF()` applied to          Date boundary calculated
                          `PaidAtUtc`                      once and compared
                                                           directly with `PaidAtUtc`

  7.3                     `LEFT(LastName, 3) = N'Abd'`     `LastName LIKE N'Abd%'`

  7.4                     `Id + 1 = 50001`                 `Id = 50000`

  7.5                     Unicode literal compared with    Non-Unicode string
                          `VARCHAR` `InvoiceNumber`        literal

  7.6                     `UPPER(Email) = UPPER(@Email)`   Direct equality
                                                           comparison, relying on
                                                           the database collation

  7.7                     Optional parameter predicate     Same predicate with
                          with `OR`                        `OPTION (RECOMPILE)`

  7.8                     `YEAR(DueAtUtc) = 2026`          Half-open date range from
                                                           2026-01-01 to 2027-01-01
  ----------------------------------------------------------------------------------

For each test, the before and after Messages output and Actual Execution
Plan were captured. Performance should be compared using logical reads
and measured elapsed/CPU time, not only the graphical plan cost
percentages.

## Task 8 --- When the Estimate Is Wrong

A practice table named `dbo.Practice_BigOrders` was created. The table
initially received 1,000 rows and its statistics were refreshed with
`FULLSCAN`. Automatic statistics updates were then disabled for the
database, and another 2,000,000 rows were inserted.

The query used a window function ordered by `Amount`:

``` sql
SELECT
    Id,
    Amount,
    Payload,
    ROW_NUMBER() OVER (ORDER BY Amount) AS rn
INTO #Ranked
FROM dbo.Practice_BigOrders;
```

### Initial observed spill

The Sort warning reported:

-   Spill level: 1
-   Spilled threads: 4
-   Pages written to `tempdb`: 54,082
-   Pages read from `tempdb`: 54,082
-   Granted memory: 819,200 KB
-   Used memory: 819,200 KB

The plan showed 2,001,000 actual rows. The stale statistics caused a
substantial cardinality-estimation error, which affected the memory
grant. The Sort could not complete entirely in its granted memory and
spilled data to `tempdb`.

### After refreshing statistics

Statistics were refreshed using:

``` sql
UPDATE STATISTICS dbo.Practice_BigOrders WITH FULLSCAN;
ALTER DATABASE LmsTrainingLab SET AUTO_UPDATE_STATISTICS ON;
```

The same query was executed again. The Sort warning still appeared. The
later captured warning showed:

-   Spill level: 1
-   Spilled threads: 4
-   Pages written to `tempdb`: 54,083
-   Pages read from `tempdb`: 54,083
-   Granted memory: 109,760 KB
-   Used memory: 109,760 KB

Therefore, refreshing statistics did **not** eliminate the spill in this
experiment. The post-refresh execution must not be described as a
successful fix.

An index was subsequently created on `Amount` including `Id` and
`Payload`:

``` sql
CREATE NONCLUSTERED INDEX IX_Practice_BigOrders_Amount
ON dbo.Practice_BigOrders (Amount)
INCLUDE (Id, Payload);
```

The query was prepared for another execution-plan check to see whether
SQL Server could read rows in the required order and avoid the explicit
Sort. The final plan and warning status must be recorded after that
test; do not claim that the warning disappeared without verifying the
final plan.

## Task 9 --- One of Each

The practice table contains 2,001,000 rows. `GroupCode` initially had no
index.

### DISTINCT on the unindexed column

``` sql
SELECT DISTINCT GroupCode
FROM dbo.Practice_BigOrders;
```

The captured plan used a Clustered Index Scan, Hash Match (Partial
Aggregate), Parallelism, and a Distinct Sort. The query returned 500
distinct values.

### DISTINCT with an index

A temporary index was created:

``` sql
CREATE NONCLUSTERED INDEX IX_Practice_BigOrders_GroupCode
ON dbo.Practice_BigOrders (GroupCode);
```

After rerunning the DISTINCT query, the plan used a Nonclustered Index
Scan and Stream Aggregate operators, with parallelism. The query
returned 500 values. The index was then dropped.

A Stream Aggregate can remove duplicates efficiently when its input is
already ordered by the grouping key. The index supplied that ordering.

### DISTINCT on a unique column

``` sql
SELECT DISTINCT Id
FROM dbo.Practice_BigOrders;
```

`Id` is the table's primary key and is unique. The captured plan had no
Aggregate operator because SQL Server can determine that duplicate
values are impossible. The observed plan used a Nonclustered Index Scan
because the earlier `IX_Practice_BigOrders_Amount` index included `Id`.
If that index is dropped, the optimizer may instead choose the clustered
primary-key index.

## Task 10 --- Numbers versus GUIDs for IDs

### Integer keys

Advantages: - Compact storage (for example, `INT` uses 4 bytes and
`BIGINT` uses 8 bytes). - Smaller indexes and generally less I/O than a
16-byte GUID key. - Convenient sequential identity generation within a
database.

Trade-offs: - Values are only unique within the scope in which they are
generated; multiple independent systems need coordination to avoid
collisions. - Sequential identifiers can expose approximate record
counts or insertion order if exposed externally.

### GUID keys

Advantages: - A 16-byte GUID can be generated independently by multiple
systems with a very low collision probability. - Useful when records are
created offline or across distributed systems before synchronization.

Trade-offs: - Larger storage and index entries than integer keys. -
Random GUID insertion can cause index fragmentation and less efficient
page usage. Sequential GUID strategies can reduce some of these effects,
but require appropriate generation and design.

### Practical choice

Use integer keys for many internally managed relational tables when
compact indexes and simple local generation are priorities. Consider
GUIDs when independent generation across distributed systems is a real
requirement. The choice should follow the system's data-generation and
integration requirements.

## Tasks 11--13

The SQL scripts implement the requested changes:

-   **11.1:** Set the passing score of DSAI courses to 65.
-   **11.2:** Assign letter grades to completed enrollments with a final
    score using the specified boundaries.
-   **11.3:** Remove the Teaching Assistant role, after removing its
    user-role references.
-   **11.4:** Create a payment staging table, insert three sample rows,
    and empty it using `TRUNCATE TABLE`.
-   **11.5:** Drop the practice tables after all required work is
    complete.
-   **12.1:** Use `UPDATE ... OUTPUT INTO` to record course pass-mark
    changes with old and new values, timestamp, and user.
-   **12.2:** Use `DELETE ... OUTPUT INTO` to archive expired
    announcements while deleting them in the same statement.
-   **13:** Use `MERGE` to insert new active courses, update changed
    courses, and hide inactive courses without deleting them. Test
    repeated runs to confirm that a third unchanged run produces no
    changes.

The data-changing scripts should be executed carefully and in separate
steps. Confirm the target rows before running destructive statements.
The Task 13 test should restore only the specific course values changed
for the test, not indiscriminately reactivate all inactive courses.
