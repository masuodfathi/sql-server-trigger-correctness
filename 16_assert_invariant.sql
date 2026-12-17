USE LoyaltyTriggerLab;
GO

CREATE OR ALTER PROCEDURE dbo.usp_AssertCustomerPoints
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM dbo.Customers AS c
        LEFT JOIN dbo.Purchases AS p
            ON c.CustomerId = p.CustomerId
        GROUP BY
            c.CustomerId,
            c.TotalPoints
        HAVING c.TotalPoints <>
            SUM(
                COALESCE(
                    CAST(p.EarnedPoints AS BIGINT), 0
                )
            )
    )
    BEGIN
        THROW 50010,
            'Business invariant violated: customer points are inconsistent.',
            1;
    END;

    SELECT 'PASS' AS TestResult;
END;
GO