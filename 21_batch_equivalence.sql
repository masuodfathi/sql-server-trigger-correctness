USE LoyaltyTriggerLab;
GO

SET NOCOUNT ON;

-- Shared dataset for both insert methods

DECLARE @TestPurchases TABLE
(
    RowId INT IDENTITY(1,1) PRIMARY KEY,
    CustomerId INT NOT NULL,
    EarnedPoints INT NOT NULL
);

INSERT INTO @TestPurchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100),
    (1, 200),
    (1, 100),
    (2, 150),
    (2, 300),
    (3, 250);

-- Verify the expected results

SELECT
    CustomerId,
    COUNT(*) AS PurchaseCount,
    SUM(EarnedPoints) AS ExpectedPoints
FROM @TestPurchases
GROUP BY CustomerId
ORDER BY CustomerId;


-- Capture initial customer balances

DECLARE @Baseline TABLE
(
    CustomerId INT PRIMARY KEY,
    InitialPoints BIGINT
);

INSERT INTO @Baseline
SELECT
    CustomerId,
    TotalPoints
FROM dbo.Customers;


-- Test A: Batch INSERT

DECLARE @BatchResults TABLE
(
    CustomerId INT PRIMARY KEY,
    BatchPoints BIGINT
);

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
SELECT
    CustomerId,
    EarnedPoints
FROM @TestPurchases;

-- Capture balance changes

INSERT INTO @BatchResults
SELECT
    c.CustomerId,
    c.TotalPoints - b.InitialPoints
FROM dbo.Customers AS c
INNER JOIN @Baseline AS b
    ON c.CustomerId = b.CustomerId;

ROLLBACK TRANSACTION;

-- Display batch results

SELECT *
FROM @BatchResults
ORDER BY CustomerId;


-- Test B: Individual INSERT operations

DECLARE @IndividualResults TABLE
(
    CustomerId INT PRIMARY KEY,
    IndividualPoints BIGINT
);

DECLARE @RowId INT = 1;
DECLARE @MaxRowId INT;

SELECT @MaxRowId = MAX(RowId)
FROM @TestPurchases;

BEGIN TRANSACTION;

WHILE @RowId <= @MaxRowId
BEGIN
    INSERT INTO dbo.Purchases
        (CustomerId, EarnedPoints)
    SELECT
        CustomerId,
        EarnedPoints
    FROM @TestPurchases
    WHERE RowId = @RowId;

    SET @RowId += 1;
END;

-- Capture balance changes

INSERT INTO @IndividualResults
SELECT
    c.CustomerId,
    c.TotalPoints - b.InitialPoints
FROM dbo.Customers AS c
INNER JOIN @Baseline AS b
    ON c.CustomerId = b.CustomerId;

ROLLBACK TRANSACTION;

-- Display individual results

SELECT *
FROM @IndividualResults
ORDER BY CustomerId;


-- Test C: Automated equivalence assertion

DECLARE @Comparison TABLE
(
    CustomerId INT PRIMARY KEY,
    ExpectedPoints BIGINT,
    BatchPoints BIGINT,
    IndividualPoints BIGINT
);

INSERT INTO @Comparison
SELECT
    b.CustomerId,
    COALESCE(e.ExpectedPoints, 0),
    br.BatchPoints,
    ir.IndividualPoints
FROM @Baseline AS b

LEFT JOIN
(
    SELECT
        CustomerId,
        SUM(CAST(EarnedPoints AS BIGINT)) AS ExpectedPoints
    FROM @TestPurchases
    GROUP BY CustomerId
) AS e
    ON b.CustomerId = e.CustomerId

LEFT JOIN @BatchResults AS br
    ON b.CustomerId = br.CustomerId

LEFT JOIN @IndividualResults AS ir
    ON b.CustomerId = ir.CustomerId;



-- Display comparison results

SELECT
    CustomerId,
    ExpectedPoints,
    BatchPoints,
    IndividualPoints,
    CASE
        WHEN BatchPoints = ExpectedPoints
         AND IndividualPoints = ExpectedPoints
        THEN 'PASS'
        ELSE 'FAIL'
    END AS TestResult
FROM @Comparison
ORDER BY CustomerId;

-- Fail automatically if any mismatch exists

IF EXISTS
(
    SELECT 1
    FROM @Comparison
    WHERE BatchPoints IS NULL
       OR IndividualPoints IS NULL
       OR BatchPoints <> ExpectedPoints
       OR IndividualPoints <> ExpectedPoints
)
BEGIN
    THROW 50025,
        'Batch and individual INSERT equivalence test failed.',
        1;
END;

PRINT 'Batch and individual INSERT equivalence test passed.';

GO