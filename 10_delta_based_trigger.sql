USE LoyaltyTriggerLab;
GO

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
GO