USE LoyaltyTriggerLab;
GO

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100),
    (1, 200),
    (2, 300);

COMMIT TRANSACTION;

-- Verify the committed data

SELECT
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints AS StoredPoints,
    COALESCE(
        SUM(CAST(p.EarnedPoints AS BIGINT)), 0
    ) AS ActualPoints,

    CASE
        WHEN c.TotalPoints =
            COALESCE(
                SUM(CAST(p.EarnedPoints AS BIGINT)), 0
            )
        THEN 'CONSISTENT'
        ELSE 'INCONSISTENT'
    END AS DataStatus

FROM dbo.Customers AS c
LEFT JOIN dbo.Purchases AS p
    ON c.CustomerId = p.CustomerId

GROUP BY
    c.CustomerId,
    c.CustomerName,
    c.TotalPoints

ORDER BY c.CustomerId;

SELECT @@TRANCOUNT AS OpenTransactions;