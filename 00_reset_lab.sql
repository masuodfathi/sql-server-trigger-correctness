-- WARNING:
-- Deletes all purchase records in the laboratory database.
-- Run only in the dedicated experimental environment.

USE LoyaltyTriggerLab;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF @@TRANCOUNT <> 0
BEGIN
    THROW 50001, 'An active transaction already exists.', 1;
END;

BEGIN TRY

    BEGIN TRANSACTION;

    DELETE FROM dbo.Purchases;

    UPDATE dbo.Customers
    SET TotalPoints = 0;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

SELECT
    (SELECT COUNT(*) FROM dbo.Customers)
        AS CustomerCount,

    (SELECT COUNT(*) FROM dbo.Purchases)
        AS PurchaseCount,

    (SELECT SUM(TotalPoints) FROM dbo.Customers)
        AS TotalStoredPoints;
GO