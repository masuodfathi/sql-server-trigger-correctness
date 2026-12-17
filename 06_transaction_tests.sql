USE LoyaltyTriggerLab;
GO

-- Before transaction

SELECT
    'Before Transaction' AS Stage,
    (SELECT COUNT(*) FROM dbo.Purchases)
        AS PurchaseCount,
    (SELECT SUM(TotalPoints) FROM dbo.Customers)
        AS StoredPoints;

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100),
    (2, 200),
    (3, 300);

-- Inside transaction

SELECT
    'Inside Transaction' AS Stage,
    (SELECT COUNT(*) FROM dbo.Purchases)
        AS PurchaseCount,
    (SELECT SUM(TotalPoints) FROM dbo.Customers)
        AS StoredPoints;

ROLLBACK TRANSACTION;

-- After rollback

SELECT
    'After Rollback' AS Stage,
    (SELECT COUNT(*) FROM dbo.Purchases)
        AS PurchaseCount,
    (SELECT SUM(TotalPoints) FROM dbo.Customers)
        AS StoredPoints;