use [LmsTrainingLab];
SELECT
    Code AS [Course Code],
    Title AS [Course Title],
    CreditHours AS [Credits]
FROM academic.Courses
ORDER BY CreditHours DESC, Title ASC;

GO

SELECT TOP (5) *
FROM [identity].[StudentProfiles]
ORDER BY NEWID();

GO

SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE DATALENGTH(Email) <>
      DATALENGTH(TRIM(CHAR(9) + CHAR(10) + CHAR(13) + CHAR(32) FROM Email));

GO

SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE Email COLLATE Latin1_General_BIN2 <>
      LOWER(Email) COLLATE Latin1_General_BIN2;

GO

SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE CHARINDEX('@', Email) = 0
   OR CHARINDEX('@', Email) = 1
   OR CHARINDEX('.', Email, CHARINDEX('@', Email)) = 0;

GO

SELECT DISTINCT
    LOWER(TRIM(SUBSTRING(Email, CHARINDEX('@', Email) + 1, 320))) AS EmailProvider
FROM[identity].[Users] 
WHERE CHARINDEX('@', Email) > 0
ORDER BY EmailProvider;

GO

SELECT *
FROM [identity].[Users]
ORDER BY
    CASE WHEN LastLoginAtUtc IS NULL THEN 1 ELSE 0 END,
    LastLoginAtUtc DESC;

GO

SELECT *
FROM finance.Payments
WHERE PaidAtUtc >= '2026-10-01'
  AND PaidAtUtc < '2026-11-01';

GO

SELECT
    Id,
    InvoiceId,
    Amount,
    PaidAtUtc AT TIME ZONE 'UTC'
               AT TIME ZONE 'Egypt Standard Time' AS PaidAtCairo
FROM finance.Payments
WHERE DATEPART(
    HOUR,
    PaidAtUtc AT TIME ZONE 'UTC'
              AT TIME ZONE 'Egypt Standard Time'
) BETWEEN 0 AND 4;

GO

SELECT *
FROM attendance.AttendanceSessions
WHERE DATEDIFF(DAY, '19000101', SessionDate) % 7 = 4;

GO

SELECT
    Id,
    PhoneNumber
FROM [identity].[Users]
WHERE PhoneNumber LIKE '01[0125][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
   OR PhoneNumber LIKE '+201[0125][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]';

GO

SELECT
    Id,
    CASE
        WHEN LEN(PhoneNumber) <= 5
            THEN REPLICATE('*', LEN(PhoneNumber))
        ELSE
            LEFT(PhoneNumber, 3)
            + REPLICATE('*', LEN(PhoneNumber) - 5)
            + RIGHT(PhoneNumber, 2)
    END AS MaskedPhone
FROM [identity].[Users]
WHERE PhoneNumber IS NOT NULL;

GO

SELECT
    InvoiceNumber,
    CAST(
        RIGHT(
            InvoiceNumber,
            CHARINDEX('-', REVERSE(InvoiceNumber)) - 1
        ) AS INT
    ) AS RunningNumber
FROM finance.Invoices
ORDER BY RunningNumber;

GO

SELECT
    Id,
    Title,
    CASE
        WHEN EstimatedMinutes IS NULL THEN N'Not set'
        ELSE CONCAT(
            EstimatedMinutes / 60,
            N' h ',
            EstimatedMinutes % 60,
            N' min'
        )
    END AS LessonLength
FROM content.Lessons;

GO

SELECT *
FROM communication.Announcements
WHERE Title LIKE N'%[0-9][%]%'
   OR Body LIKE N'%[0-9][%]%';

GO

SELECT TOP (5) WITH TIES *
FROM finance.Invoices
ORDER BY TotalAmount DESC;

GO

SELECT TOP (10) PERCENT WITH TIES *
FROM finance.Payments
ORDER BY Amount DESC;

GO

SELECT *
FROM delivery.Sections
WHERE Location <> N'Hall A'
   OR Location IS NULL;

GO

SELECT
    InvoiceNumber,
    TotalAmount - PaidAmount AS AmountOwed,
    CASE
        WHEN PaidAmount > 0 THEN 'Partially Paid'
        ELSE 'Not Paid'
    END AS PaymentState,
    CASE
        WHEN DueAtUtc < SYSUTCDATETIME() THEN 'Overdue'
        ELSE 'Not Overdue'
    END AS OverdueState,
    CAST(
        ISNULL(
            100.0 * PaidAmount / NULLIF(TotalAmount, 0),
            0
        ) AS DECIMAL(5,1)
    ) AS PercentPaid
FROM finance.Invoices
WHERE PaidAmount < TotalAmount
ORDER BY AmountOwed DESC;

GO

SELECT *
FROM [identity].[Users]
ORDER BY CreatedAtUtc DESC, Id DESC
OFFSET 40 ROWS
FETCH NEXT 20 ROWS ONLY;

GO

DECLARE @LastSeenId BIGINT = 0;

SELECT TOP (50) *
FROM operations.AuditLogs
WHERE Id > @LastSeenId
ORDER BY Id;

GO

SELECT TOP (10) *
FROM finance.Payments
ORDER BY PaidAtUtc DESC, Id DESC;

GO

SELECT TOP (10)
    UPPER(TRIM(Title)) AS LessonTitle,
    LEN(TRIM(Title)) AS TitleLength,
    CASE
        WHEN MAX(EstimatedMinutes) IS NULL THEN 'Not set'
        WHEN MAX(EstimatedMinutes) <= 15 THEN 'Quick'
        WHEN MAX(EstimatedMinutes) <= 45 THEN 'Standard'
        ELSE 'Long'
    END AS LessonType
FROM content.Lessons
WHERE IsPublished = 1
  AND LEN(TRIM(Title)) > 40
GROUP BY
    UPPER(TRIM(Title)),
    LEN(TRIM(Title))
ORDER BY TitleLength DESC, LessonTitle;

GO

SELECT TOP (12)
    CONVERT(CHAR(7), DueAtUtc, 126) AS DueMonth,
    CurrencyCode,
    CASE
        WHEN PaidAmount > 0 THEN 'Partially Paid'
        ELSE 'Not Paid'
    END AS PaymentState,
    COUNT(*) AS InvoiceCount,
    SUM(TotalAmount - PaidAmount) AS TotalOwed
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount
GROUP BY
    CONVERT(CHAR(7), DueAtUtc, 126),
    CurrencyCode,
    CASE
        WHEN PaidAmount > 0 THEN 'Partially Paid'
        ELSE 'Not Paid'
    END
ORDER BY DueMonth DESC, CurrencyCode, PaymentState;

GO
