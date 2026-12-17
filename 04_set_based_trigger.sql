USE LoyaltyTriggerLab;
GO

CREATE OR ALTER TRIGGER dbo.trg_UpdatePoints
ON dbo.Purchases
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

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
END;
GO