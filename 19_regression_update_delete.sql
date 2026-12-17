USE LoyaltyTriggerLab;
GO

BEGIN TRY

    BEGIN TRANSACTION;

    -- Verify initial consistency
    EXEC dbo.usp_AssertCustomerPoints;

    -- Arrange: Create test purchases
    INSERT INTO dbo.Purchases
        (CustomerId, EarnedPoints)
    VALUES
        (1, 100),
        (1, 200),
        (2, 300),
        (3, 400);

    EXEC dbo.usp_AssertCustomerPoints;

    -- Act: Update purchases
    UPDATE dbo.Purchases
    SET EarnedPoints = EarnedPoints + 50
    WHERE CustomerId = 1;

    -- Assert
    EXEC dbo.usp_AssertCustomerPoints;

    SELECT
        'Multi-row UPDATE' AS TestName,
        'PASS' AS TestResult;

    -- Act: Delete purchases
    DELETE FROM dbo.Purchases
    WHERE CustomerId = 1;

    -- Assert
    EXEC dbo.usp_AssertCustomerPoints;

    SELECT
        'Multi-row DELETE' AS TestName,
        'PASS' AS TestResult;

    ROLLBACK TRANSACTION;

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify consistency after rollback
EXEC dbo.usp_AssertCustomerPoints;
GO