use LmsTrainingLab;
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Users_Email'
      AND object_id = OBJECT_ID('identity.Users')
)
CREATE INDEX IX_Users_Email
ON [identity].[Users] (Email)
INCLUDE (FirstName, LastName);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Users_LastName'
      AND object_id = OBJECT_ID('identity.Users')
)
CREATE INDEX IX_Users_LastName
ON [identity].[Users] (LastName)
INCLUDE (FirstName, Email);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Users_CreatedAtUtc'
      AND object_id = OBJECT_ID('identity.Users')
)
CREATE INDEX IX_Users_CreatedAtUtc
ON[identity].[Users] (CreatedAtUtc)
INCLUDE (Email);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Payments_PaidAtUtc'
      AND object_id = OBJECT_ID('finance.Payments')
)
CREATE INDEX IX_Payments_PaidAtUtc
ON finance.Payments (PaidAtUtc)
INCLUDE (InvoiceId, Amount);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Invoices_Number'
      AND object_id = OBJECT_ID('finance.Invoices')
)
CREATE INDEX IX_Invoices_Number
ON finance.Invoices (InvoiceNumber);

GO
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT Id, Email
FROM [identity].[Users]
WHERE YEAR(CreatedAtUtc) = 2026
  AND MONTH(CreatedAtUtc) = 3;

  SELECT Id, Email
FROM [identity].[Users]
WHERE CreatedAtUtc >= '2026-03-01'
  AND CreatedAtUtc < '2026-04-01';

  SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE DATEDIFF(DAY, PaidAtUtc, SYSUTCDATETIME()) <= 30;

SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE PaidAtUtc >= DATEADD(
    DAY,
    -30,
    CAST(CAST(SYSUTCDATETIME() AS DATE) AS DATETIME2)
);

SELECT Id, FirstName, LastName
FROM [identity].[Users]
WHERE LEFT(LastName, 3) = N'Abd';

SELECT Id, FirstName, LastName
FROM [identity].[Users]
WHERE LastName LIKE N'Abd%';

SELECT *
FROM operations.AuditLogs
WHERE Id + 1 = 50001;

SELECT *
FROM operations.AuditLogs
WHERE Id = 50000;

SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = N'LAB-INV-2026-000001';

SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = 'LAB-INV-2026-000001';

DECLARE @Email NVARCHAR(320) = N'...';
SELECT Id, FirstName, LastName
FROM [identity].[Users]
WHERE UPPER(Email) = UPPER(@Email);
Go;
DECLARE @Email NVARCHAR(320) = N'...';
SELECT Id, FirstName, LastName
FROM [identity].[Users]
WHERE Email = @Email;

DECLARE @LastName NVARCHAR(100) = N'Hassan';

SELECT Id, FirstName, Email
FROM [identity].[Users]
WHERE (@LastName IS NULL
       OR LastName = @LastName);
Go;
DECLARE @LastName NVARCHAR(100) = N'Hassan';
SELECT Id, FirstName, Email
FROM [identity].[Users]
WHERE (@LastName IS NULL
       OR LastName = @LastName)
OPTION (RECOMPILE);

SELECT Id, InvoiceNumber, DueAtUtc
FROM finance.Invoices
WHERE YEAR(DueAtUtc) = 2026;

SELECT Id, InvoiceNumber, DueAtUtc
FROM finance.Invoices
WHERE DueAtUtc >= '2026-01-01'
  AND DueAtUtc < '2027-01-01';