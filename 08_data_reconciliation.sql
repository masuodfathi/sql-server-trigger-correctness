USE LoyaltyTriggerLab;
GO

-- Recalculate customer points from the source of truth

BEGIN TRANSACTION;

;WITH ActualPoints AS
(
    SELECT
        CustomerId,
        SUM(CAST(EarnedPoints AS BIGINT)) AS Points
    FROM dbo.Purchases
    GROUP BY CustomerId
)
UPDATE c
SET c.TotalPoints = COALESCE(p.Points, 0)
FROM dbo.Customers AS c
LEFT JOIN ActualPoints AS p
    ON c.CustomerId = p.CustomerId
WHERE c.TotalPoints <> COALESCE(p.Points, 0);

COMMIT TRANSACTION;

-- Verify data consistency

SELECT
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
    c.TotalPoints
ORDER BY c.CustomerId;