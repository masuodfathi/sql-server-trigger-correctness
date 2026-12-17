USE LoyaltyTriggerLab;
GO

BEGIN TRY

    BEGIN TRANSACTION;

    -- Intentionally corrupt customer points

    UPDATE dbo.Customers
    SET TotalPoints = TotalPoints + 500
    WHERE CustomerId = 1;

    -- The assertion must detect the inconsistency

    EXEC dbo.usp_AssertCustomerPoints;

    ROLLBACK TRANSACTION;

    THROW 50011,
        'FAIL: Assertion did not detect inconsistent data.',
        1;

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 50010
    BEGIN
        SELECT
            'PASS' AS TestResult,
            ERROR_NUMBER() AS ErrorNumber,
            ERROR_MESSAGE() AS DetectedError;
    END
    ELSE
    BEGIN
        THROW;
    END;

END CATCH;
GO

-- Verify that rollback restored consistency

EXEC dbo.usp_AssertCustomerPoints;
GO