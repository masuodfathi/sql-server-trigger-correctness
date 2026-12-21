# SQL Server Trigger Correctness Lab

**1,000 purchases. Zero SQL errors. 99.9% of loyalty points unaccounted for.**

An experimental case study exploring data integrity, SQL Server triggers, transaction atomicity, data reconciliation, and concurrency.

## Quick Start

### Prerequisites

- Docker Engine or Docker Desktop
- Bash
- Git

SQLCMD is provided by the SQL Server container. A separate host installation is not required.

### 1. Clone the Repository

```bash
git clone https://github.com/masuodfathi/sql-server-trigger-correctness.git
cd sql-server-trigger-correctness
```

### 2. Start SQL Server

Choose a strong password for the local experimental environment.

```bash
read -rsp "SQL Server password: " MSSQL_SA_PASSWORD
echo
export MSSQL_SA_PASSWORD

docker run -d \
  --name sql-trigger-lab \
  -e ACCEPT_EULA=Y \
  -e MSSQL_SA_PASSWORD \
  mcr.microsoft.com/mssql/server:2022-latest

unset MSSQL_SA_PASSWORD
```

### 3. Wait for SQL Server Initialization

```bash
docker logs --tail 30 sql-trigger-lab
```

Wait until SQL Server reports:

```text
SQL Server is now ready for client connections.
```

### 4. Run the Automated Regression Suite

```bash
chmod +x run-tests.sh
./run-tests.sh
```

The runner automatically initializes the database, creates the required tables, seeds the initial customers, deploys the trigger and assertion procedure, and executes the regression tests.

Expected output:

```text
All regression tests passed.
Regression suite completed successfully.
```

Verify the exit code:

```bash
echo $?
```

A successful execution returns `0`.

### 5. Clean Up

To remove the experimental container and its associated database environment:

```bash
docker rm -f sql-trigger-lab
```

Warning: This command removes the experimental container. Do not run it against a container containing important data.

### Security Note

The project uses the SQL Server administrator account for local laboratory purposes only. Production environments should use least-privilege database accounts and appropriate secret management.

## Background

This project was inspired by a customer loyalty and accounting system I previously developed for a real business.

The system managed customer purchases, loyalty points, and financial reporting. Maintaining accurate customer balances was an important business requirement.

For this case study, I recreated a simplified version of that domain to investigate how seemingly correct database triggers can silently violate business rules.

All experimental results were obtained in a local SQL Server 2022 environment.

## Business Invariant

For every customer, the stored loyalty balance must equal the sum of points earned from their purchases.

```text
Customer.TotalPoints = SUM(Purchases.EarnedPoints)
```

The objective is to preserve this invariant across different data modification scenarios.

## Database Design

```text
Customers
---------
CustomerId (PK)
CustomerName
TotalPoints

       1
       |
       N

Purchases
---------
PurchaseId (PK)
CustomerId (FK)
EarnedPoints
```

The Purchases table is the source of truth, while Customers.TotalPoints stores a derived aggregate.

This design allows direct access to customer balances without recalculating their entire purchase history on every read.

However, maintaining redundant data introduces additional consistency requirements.

## Experiment 1 — The Single-Row Assumption

The initial trigger implementation assumed that each INSERT statement would affect only one row.

This assumption is incorrect because SQL Server DML triggers execute at the statement level, not once per affected row.

### Observed Results

| Scenario | Expected Points | Stored Points | Discrepancy |
|---|---:|---:|---:|
| Single-row insert | 100 | 100 | 0% |
| Multiple purchases | 600 | 100 | 83.33% |
| Multiple customers | 1,000 | 100 | 90% |
| 1,000-row batch | 10,000 | 10 | 99.9% |

The most concerning finding was that the INSERT statements completed without SQL errors.

The purchases existed in the database, but the derived customer balances were incorrect.

## Experiment 2 — Set-Based Processing

The second implementation treated the inserted logical table as a collection of rows.

Instead of assigning individual values to scalar variables, it grouped incoming purchases by customer and aggregated their points before updating customer balances.

```sql
;WITH PointsByCustomer AS
(
    SELECT
        CustomerId,
        SUM(CAST(EarnedPoints AS BIGINT)) AS Points
    FROM inserted
    GROUP BY CustomerId
)
UPDATE c
SET c.TotalPoints = c.TotalPoints + p.Points
FROM dbo.Customers AS c
INNER JOIN PointsByCustomer AS p
    ON c.CustomerId = p.CustomerId;
```

All four INSERT scenarios passed after this change.

The 1,000-row batch produced the expected 10,000 points with zero discrepancy.

However, this implementation still did not handle UPDATE or DELETE operations.

## Experiment 3 — Atomicity vs. Business Correctness

Two transaction scenarios were investigated.

### Transaction Rollback

| Stage | Purchases | Stored Points |
|---|---:|---:|
| Before transaction | 0 | 0 |
| Inside transaction | 3 | 600 |
| After rollback | 0 | 0 |

Both the purchase records and trigger-generated balance changes were rolled back.

### Successful Commit with Incorrect Data

The original flawed trigger was restored temporarily.

A transaction successfully committed three purchases worth 600 points, while the stored customer balances accounted for only 100 points.

No transaction remained open.

This demonstrates an important distinction:

**Atomicity ensures that transactional changes succeed or fail together. It does not guarantee that the implemented business logic is correct.**

## Experiment 4 — Data Reconciliation

Correcting a trigger does not automatically repair previously inconsistent data.

A reconciliation script was introduced to rebuild customer balances from the purchase records.

| Customer | Before Repair | After Repair |
|---|---:|---:|
| Alice | 100 | 300 |
| Bob | 0 | 300 |
| Charlie | 0 | 0 |

All 500 previously unaccounted-for points were recovered.

This experiment highlights the difference between correcting application logic and repairing historical data.

## Experiment 5 — Delta-Based Trigger

The third implementation extended the design to support INSERT, UPDATE, and DELETE.

Instead of recalculating the entire purchase history, it computes the net change in points for each affected customer.

```text
Delta = New Points - Old Points
```

### Implementation

```sql
CREATE OR ALTER TRIGGER dbo.trg_UpdatePoints
ON dbo.Purchases
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH PointChanges AS
    (
        SELECT
            CustomerId,
            CAST(EarnedPoints AS BIGINT) AS Delta
        FROM inserted

        UNION ALL

        SELECT
            CustomerId,
            -CAST(EarnedPoints AS BIGINT) AS Delta
        FROM deleted
    ),
    AggregatedChanges AS
    (
        SELECT
            CustomerId,
            SUM(Delta) AS TotalDelta
        FROM PointChanges
        GROUP BY CustomerId
    )
    UPDATE c
    SET c.TotalPoints = c.TotalPoints + a.TotalDelta
    FROM dbo.Customers AS c
    INNER JOIN AggregatedChanges AS a
        ON c.CustomerId = a.CustomerId
    WHERE a.TotalDelta <> 0;
END;
```

This approach also handles customer reassignment without requiring a separate conditional branch.

When a purchase moves to another customer, the old customer receives a negative delta and the new customer receives a positive delta.

## Experiment 6 — Concurrency and Lock Contention

Two independent database sessions were used to insert purchases for the same customer.

One transaction was intentionally held open while another attempted to insert a purchase.

Blocking was observed using SQL Server's dynamic management views.

```sql
SELECT
    session_id,
    blocking_session_id,
    status,
    wait_type,
    wait_time,
    wait_resource
FROM sys.dm_exec_requests
WHERE database_id = DB_ID('LoyaltyTriggerLab')
    AND blocking_session_id <> 0;
```

### Observed Blocking

| Metric | Observed Value |
|---|---|
| Blocked session | 63 |
| Blocking session | 59 |
| Status | suspended |
| Wait type | LCK_M_S |
| Wait time at observation | 2,167 ms |
| Resource type | KEY |

The observed wait indicates that a session was waiting to acquire a shared lock.

Following the concurrent transaction experiments, all customer balances remained consistent with their purchase records.

### Architectural Trade-off

Maintaining a stored aggregate can reduce read-side computation, but it introduces additional write-side work and potential lock contention.

Frequently updated customer records may become contention hotspots.

Correctness and scalability must therefore be evaluated separately.

## Final Regression Results

The original INSERT test scenarios were repeated against the delta-based implementation.

The final batch experiment included 11 existing purchases and 1,000 newly inserted purchases.

| Metric | Result |
|---|---:|
| Total purchases | 1,011 |
| Expected points | 11,800 |
| Stored points | 11,800 |
| Missing points | 0 |
| Discrepancy | 0% |

## Automated Regression Testing

The project includes an automated regression suite that validates customer loyalty balances against the underlying purchase records.

The stored procedure `dbo.usp_AssertCustomerPoints` independently calculates expected customer balances and raises SQL Server error `50010` when the business invariant is violated.

### Automated Test Coverage

| Test Scenario | Result |
|---|---|
| Intentional invariant violation | PASS |
| Multi-row INSERT | PASS |
| Multi-row UPDATE | PASS |
| Multi-row DELETE | PASS |
| Consistency after transaction rollback | PASS |
| Clean Docker environment initialization | PASS |
| End-to-end error propagation | PASS |

### Failure Propagation

The regression runner propagates unhandled SQL errors through SQLCMD, Docker, and Bash.

```text
SQL Server THROW
        |
        v
SQLCMD (-b)
        |
        v
Docker exec
        |
        v
Bash (set -e)
        |
        v
Non-zero exit code
```

An intentional SQL error was injected to verify this behavior.

| Execution Scenario | Exit Code |
|---|---:|
| Successful regression suite | 0 |
| Intentional SQL failure | 1 |
| Successful execution after removing the failure | 0 |

The runner supports non-interactive execution and can be integrated into a future CI/CD pipeline.

### Implementation Comparison

| Capability | Scalar | Set-Based | Delta-Based |
|---|---|---|---|
| Single-row INSERT | Pass | Pass | Pass |
| Multi-row INSERT | Fail | Pass | Pass |
| Batch INSERT | Fail | Pass | Pass |
| UPDATE | Fail | Fail | Pass |
| DELETE | Fail | Fail | Pass |
| Customer reassignment | Fail | Fail | Pass |
| Concurrent writes | Not tested | Not tested | Pass in tested scenario |

## Batch vs. Individual INSERT Equivalence

To verify that trigger correctness is independent of how
purchases are inserted, the same dataset was processed
using two different approaches:

- A single multi-row INSERT statement.
- Six individual INSERT statements.

The dataset includes multiple customers and repeated
purchases with identical point values.

### Observed Results

| Customer | Expected | Batch | Individual | Result |
|---|---:|---:|---:|---|
| Alice | 400 | 400 | 400 | PASS |
| Bob | 450 | 450 | 450 | PASS |
| Charlie | 250 | 250 | 250 | PASS |
| Total | 1,100 | 1,100 | 1,100 | PASS |

Both approaches produced identical per-customer balances.

Each result was independently validated against the
expected points calculated from the input dataset.

### Negative Testing

A one-point discrepancy was intentionally introduced
to verify that the automated assertion detects mismatches.

SQL Server correctly raised error 50025.

The equivalence test is now included in the automated
regression suite.

[View the SQL test](21_batch_equivalence.sql)

## Repository Structure

```text
sql-server-trigger-correctness/
├── .gitignore
├── README.md
├── run-tests.sh
├── 00_reset_lab.sql
├── 01_setup.sql
├── 02_flawed_trigger.sql
├── 03_test_flawed_trigger.sql
├── 04_set_based_trigger.sql
├── 05_test_set_based_trigger.sql
├── 06_transaction_tests.sql
├── 07_commit_correctness.sql
├── 08_data_reconciliation.sql
├── 09_update_delete_tests.sql
├── 10_delta_based_trigger.sql
├── 11_customer_reassignment.sql
├── 12_concurrency_session_a.sql
├── 13_concurrency_session_b.sql
├── 14_monitor_blocking.sql
├── 15_final_verification.sql
├── 16_assert_invariant.sql
├── 17_test_assertion.sql
├── 18_regression_insert.sql
├── 19_regression_update_delete.sql
└── 20_run_regression_suite.sql
├── 21_batch_equivalence.sql
```

Scripts `00` through `15` support the individual engineering experiments.

Scripts `16` through `2۱` implement business invariant assertions and automated regression testing.

The Bash runner coordinates database initialization and automated test execution inside the Docker environment.

## Technology

- Microsoft SQL Server 2022 Developer Edition
- T-SQL
- Docker
- Linux / Ubuntu
- Visual Studio Code
- SQL Server Dynamic Management Views
- Bash Scripting
- SQLCMD

## Engineering Takeaways

1. Design SQL Server triggers for sets of rows, not individual records.
2. Successful SQL execution does not guarantee business correctness.
3. Transaction atomicity cannot compensate for incorrect business logic.
4. Bug fixes may require historical data reconciliation.
5. Derived data must be maintained throughout its entire lifecycle.
6. Read optimization can introduce write contention.
7. Regression tests should validate business invariants rather than simply check whether statements execute successfully.

## Scope and Limitations

This repository is an experimental engineering study, not a production-ready loyalty system.

The experiments focus on correctness and selected concurrency scenarios.

Comprehensive performance benchmarking, deadlock testing, high-volume concurrent workloads, and operations that bypass DML triggers remain outside the current scope.

The original business project inspired the domain. The failures and measurements documented here were reproduced in a controlled laboratory environment.

The automated regression suite covers selected INSERT,
UPDATE, DELETE, and rollback scenarios. Concurrency
experiments are executed separately.

CI/CD integration is not currently implemented.

## Author

**Masoud Fathi**

Software Engineer | Backend Engineering | Database Design | Data Analytics