USE LoyaltyTriggerLab;
GO

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100);

SELECT
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,
    COALESCE(SUM(CAST(p.EarnedPoints AS BIGINT)), 0)
        AS ActualPoints
FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId
GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints;

ROLLBACK TRANSACTION;


GO

-- T02: Multiple purchases for the same customer

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100),
    (1, 200),
    (1, 300);

SELECT
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,
    COALESCE(SUM(CAST(p.EarnedPoints AS BIGINT)), 0)
        AS ActualPoints,

    COALESCE(SUM(CAST(p.EarnedPoints AS BIGINT)), 0)
        - c.TotalPoints AS MissingPoints

FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId
GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints;

ROLLBACK TRANSACTION;


GO

-- T03: Multiple purchases for different customers

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100),
    (1, 200),
    (2, 150),
    (2, 300),
    (3, 250);

SELECT
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,

    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) AS ActualPoints,

    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) - c.TotalPoints AS MissingPoints

FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId

GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints

ORDER BY c.CustomerId;

ROLLBACK TRANSACTION;

GO

-- T04: Batch insert of 1,000 purchases

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
SELECT
    ((value - 1) % 3) + 1,
    10
FROM GENERATE_SERIES(1, 1000);

SELECT
    c.CustomerId,
    c.CustomerName,
    COUNT(p.PurchaseId) AS PurchaseCount,
    c.TotalPoints AS StoredPoints,

    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) AS ActualPoints,

    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) - c.TotalPoints AS MissingPoints

FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId

GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints

ORDER BY c.CustomerId;

SELECT
    COUNT(*) AS TotalPurchases,
    SUM(CAST(EarnedPoints AS BIGINT)) AS ActualPoints,
    (SELECT SUM(TotalPoints) FROM dbo.Customers)
        AS StoredPoints
FROM dbo.Purchases;

ROLLBACK TRANSACTION;