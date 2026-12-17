USE LoyaltyTriggerLab;
GO

SELECT @@SPID AS SessionB;

SET LOCK_TIMEOUT 60000;

BEGIN TRANSACTION;

INSERT INTO dbo.Purchases
    (CustomerId, EarnedPoints)
VALUES
    (1, 200);

COMMIT TRANSACTION;

SELECT *
FROM dbo.Customers
WHERE CustomerId = 1;