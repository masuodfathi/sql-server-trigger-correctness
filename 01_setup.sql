-- SQL Server Trigger Correctness Lab
-- Initialize the laboratory database and schema.
-- Existing experimental data is preserved.

USE master;
GO

IF DB_ID(N'LoyaltyTriggerLab') IS NULL
BEGIN
    CREATE DATABASE LoyaltyTriggerLab;
END;
GO

USE LoyaltyTriggerLab;
GO

-- Create Customers table

IF OBJECT_ID(N'dbo.Customers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Customers
    (
        CustomerId INT PRIMARY KEY,
        CustomerName NVARCHAR(100) NOT NULL,
        TotalPoints BIGINT NOT NULL DEFAULT 0
    );
END;
GO

-- Create Purchases table

IF OBJECT_ID(N'dbo.Purchases', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Purchases
    (
        PurchaseId INT IDENTITY(1,1) PRIMARY KEY,
        CustomerId INT NOT NULL,
        EarnedPoints INT NOT NULL,

        CONSTRAINT FK_Purchases_Customers
            FOREIGN KEY (CustomerId)
            REFERENCES dbo.Customers(CustomerId)
    );
END;
GO

-- Seed initial customers

INSERT INTO dbo.Customers
    (CustomerId, CustomerName)
SELECT
    s.CustomerId,
    s.CustomerName
FROM
(
    VALUES
        (1, N'Alice'),
        (2, N'Bob'),
        (3, N'Charlie')
) AS s(CustomerId, CustomerName)
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Customers AS c
    WHERE c.CustomerId = s.CustomerId
);
GO

-- Verify initialization

SELECT *
FROM dbo.Customers
ORDER BY CustomerId;
GO