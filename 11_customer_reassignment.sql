USE LoyaltyTriggerLab;
GO

BEGIN TRANSACTION;

-- Transfer Alice's purchases to Charlie

UPDATE dbo.Purchases
SET CustomerId = 3
WHERE CustomerId = 1;

-- Verify business invariant

SELECT
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,

    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) AS ActualPoints,

    CASE
        WHEN c.TotalPoints = COALESCE(
            SUM(CAST(p.EarnedPoints AS BIGINT)), 0
        )
        THEN 'PASS'
        ELSE 'FAIL'
    END AS TestResult

FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId

GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints

ORDER BY c.CustomerId;

ROLLBACK TRANSACTION;