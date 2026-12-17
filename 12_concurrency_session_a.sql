USE LoyaltyTriggerLab;
GO

SELECT @@SPID AS SessionA;

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 100);

-- Keep the transaction open for 30 seconds
WAITFOR DELAY '00:00:30';

COMMIT TRANSACTION;

SELECT *
FROM dbo.Customers
WHERE CustomerId = 1;