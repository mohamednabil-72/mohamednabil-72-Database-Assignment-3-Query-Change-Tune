use [LmsTrainingLab];

IF OBJECT_ID('tempdb..#OverdueInvoices') IS NOT NULL
    DROP TABLE #OverdueInvoices;

SELECT
    i.Id AS InvoiceId,
    i.InvoiceNumber,
    i.StudentId,
    (
        SELECT sp.StudentNumber
        FROM [identity].[StudentProfiles] AS sp
        WHERE sp.Id = i.StudentId
    ) AS StudentNumber,
    i.CurrencyCode,
    i.TotalAmount AS InvoiceAmount,
    i.PaidAmount,
    i.TotalAmount - i.PaidAmount AS RemainingAmount,
    i.DueAtUtc,
    DATEDIFF(DAY, i.DueAtUtc, SYSUTCDATETIME()) AS DaysLate,
    CASE
        WHEN i.DueAtUtc < DATEADD(MONTH, -2, SYSUTCDATETIME())
             OR i.TotalAmount - i.PaidAmount > 10000
            THEN 'Urgent'
        WHEN i.DueAtUtc < DATEADD(MONTH, -1, SYSUTCDATETIME())
            THEN 'Medium'
        ELSE 'Low'
    END AS Priority
INTO #OverdueInvoices
FROM finance.Invoices AS i
WHERE i.DueAtUtc < SYSUTCDATETIME()
  AND i.PaidAmount < i.TotalAmount;

SELECT *
FROM #OverdueInvoices
ORDER BY
    CASE Priority
        WHEN 'Urgent' THEN 1
        WHEN 'Medium' THEN 2
        ELSE 3
    END,
    RemainingAmount DESC;

GO

INSERT INTO academic.Departments (Name, Code)
VALUES
    (N'Data Science & Artificial Intelligence', 'DSAI');

DECLARE @DeptId INT = SCOPE_IDENTITY();

INSERT INTO academic.Courses
    (DepartmentId, Code, Title, CreditHours, PassingScore)
VALUES
    (@DeptId, 'DSAI-101', N'Introduction to Data Analysis', 3, 60);

INSERT INTO delivery.AcademicTerms
    (AcademicYear, TermCode, Name, StartDate, EndDate,
     RegistrationStartDate, RegistrationEndDate)
VALUES
    (2027, 'SUM', N'Summer 2027',
     '2027-06-15', '2027-08-31',
     '2027-05-01', '2027-06-10');

INSERT INTO communication.Announcements
    (SectionId, Title, Body, PublishedAtUtc, CreatedAtUtc)
VALUES
    (
        NULL,
        N'Summer 2027 registration opens',
        N'Summer 2027 registration opens on 1 May 2027.',
        SYSUTCDATETIME(),
        SYSUTCDATETIME()
    );

INSERT INTO [identity].[Roles] (Code, Name)
VALUES ('TA', N'Teaching Assistant');

GO

DECLARE @StartValue BIGINT;

SELECT
    @StartValue = ISNULL(
        MAX(TRY_CONVERT(BIGINT, RIGHT(InvoiceNumber, 6))),
        0
    ) + 1
FROM finance.Invoices
WHERE InvoiceNumber LIKE
    'LAB-INV-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]';

IF OBJECT_ID(N'finance.InvoiceNumberSeq', N'SO') IS NULL
BEGIN
    DECLARE @SQL NVARCHAR(MAX);

    SET @SQL =
        N'CREATE SEQUENCE finance.InvoiceNumberSeq
          AS BIGINT
          START WITH ' + CAST(@StartValue AS NVARCHAR(20)) + N'
          INCREMENT BY 1
          NO CACHE;';

    EXEC sys.sp_executesql @SQL;
END;

GO

DECLARE @StudentId BIGINT;
DECLARE @TermId INT;

SELECT TOP (1)
    @StudentId = Id
FROM [identity].[StudentProfiles]
ORDER BY Id;

SELECT TOP (1)
    @TermId = Id
FROM delivery.AcademicTerms
ORDER BY StartDate DESC;

IF @StudentId IS NULL OR @TermId IS NULL
    THROW 50001, 'Student or academic term was not found.', 1;

INSERT INTO finance.Invoices
    (InvoiceNumber, StudentId, TermId, CurrencyCode,
     IssuedAtUtc, DueAtUtc, TotalAmount, PaidAmount, CreatedAtUtc)
VALUES
    (
        CONCAT(
            'LAB-INV-',
            YEAR(SYSUTCDATETIME()),
            '-',
            RIGHT(
                CONCAT('000000',
                    NEXT VALUE FOR finance.InvoiceNumberSeq),
                6
            )
        ),
        @StudentId,
        @TermId,
        'EGP',
        SYSUTCDATETIME(),
        DATEADD(DAY, 30, SYSUTCDATETIME()),
        4500,
        0,
        SYSUTCDATETIME()
    );

SELECT TOP (1) *
FROM finance.Invoices
ORDER BY Id DESC;

GO

BEGIN TRANSACTION;

SELECT NEXT VALUE FOR finance.InvoiceNumberSeq
    AS NumberTakenInsideTransaction;

ROLLBACK TRANSACTION;

SELECT NEXT VALUE FOR finance.InvoiceNumberSeq
    AS NextNumberAfterRollback;

GO

DECLARE @NewTermId INT;
DECLARE @PreviousTermId INT;

SELECT @NewTermId = Id
FROM delivery.AcademicTerms
WHERE Name = N'Summer 2027';

SELECT TOP (1)
    @PreviousTermId = Id
FROM delivery.AcademicTerms
WHERE StartDate < '2027-06-15'
ORDER BY StartDate DESC;

IF @NewTermId IS NULL OR @PreviousTermId IS NULL
    THROW 50002, 'Required academic term was not found.', 1;

INSERT INTO delivery.Sections
    (CourseId, TermId, SectionCode, Capacity, Location,
     CreatedAtUtc, DeliveryMode, Status)
OUTPUT
    inserted.Id,
    inserted.CourseId,
    inserted.TermId,
    inserted.SectionCode,
    inserted.Capacity,
    inserted.Location,
    inserted.DeliveryMode,
    inserted.Status
SELECT
    CourseId,
    @NewTermId,
    SectionCode,
    Capacity,
    Location,
    SYSUTCDATETIME(),
    DeliveryMode,
    Status
FROM delivery.Sections
WHERE TermId = @PreviousTermId;

GO
