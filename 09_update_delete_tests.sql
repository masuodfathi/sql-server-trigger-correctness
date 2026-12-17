USE LoyaltyTriggerLab;
GO

BEGIN TRANSACTION;

-- T09-A: Correct an existing purchase

UPDATE dbo.Purchases
SET EarnedPoints = EarnedPoints + 50
WHERE CustomerId = 1;

SELECT
    'After UPDATE' AS Stage,
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,
    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) AS ActualPoints
FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId
GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints;

-- T09-B: Cancel Bob's purchases

DELETE FROM dbo.Purchases
WHERE CustomerId = 2;

SELECT
    'After DELETE' AS Stage,
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,
    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) AS ActualPoints
FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId
GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints;

ROLLBACK TRANSACTION;