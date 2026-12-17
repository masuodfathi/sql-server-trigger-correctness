-- Version 1: Scalar-based trigger
--
-- WARNING: Intentionally incorrect implementation.
-- This trigger demonstrates the single-row assumption
-- in SQL Server DML triggers.
--
-- For educational and experimental purposes only.
-- Do not use in production.
USE LoyaltyTriggerLab;
GO

CREATE OR ALTER TRIGGER dbo.trg_UpdatePoints
ON dbo.Purchases
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CustomerId INT;
    DECLARE @Points INT;

    SELECT
        @CustomerId = CustomerId,
        @Points = EarnedPoints
    FROM inserted;

    UPDATE dbo.Customers
    SET TotalPoints = TotalPoints + @Points
    WHERE CustomerId = @CustomerId;
END;
GO
