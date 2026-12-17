USE LoyaltyTriggerLab;
GO

BEGIN TRY

    BEGIN TRANSACTION;

    -- Verify the initial state
    EXEC dbo.usp_AssertCustomerPoints;

    -- Insert multiple purchases
    INSERT INTO dbo.Purchases
        (CustomerId, EarnedPoints)
    VALUES
        (1, 100),
        (1, 200),
        (2, 300),
        (3, 400);

    -- Automatically verify data integrity
    EXEC dbo.usp_AssertCustomerPoints;

    ROLLBACK TRANSACTION;

    SELECT
        'Multi-row INSERT' AS TestName,
        'PASS' AS TestResult;

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO