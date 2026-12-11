use LmsTrainingLab;


UPDATE academic.Courses
SET PassingScore = 65
WHERE Code LIKE 'DSAI-%';

UPDATE delivery.Enrollments
SET FinalGrade = CASE
    WHEN FinalScore >= 90 THEN 'A'
    WHEN FinalScore >= 80 THEN 'B'
    WHEN FinalScore >= 70 THEN 'C'
    WHEN FinalScore >= 60 THEN 'D'
    ELSE 'F'
END
WHERE CompletedAtUtc IS NOT NULL
  AND FinalScore IS NOT NULL;


DECLARE @TeachingAssistantRoleId SMALLINT;

SELECT @TeachingAssistantRoleId = Id
FROM [identity].[Roles]
WHERE Name = N'Teaching Assistant';

IF @TeachingAssistantRoleId IS NOT NULL
BEGIN
    DELETE FROM [identity].[Roles]
    WHERE Id = @TeachingAssistantRoleId;

    DELETE FROM[identity].[Roles]
    WHERE Id = @TeachingAssistantRoleId;
END;



DROP TABLE IF EXISTS dbo.Practice_PaymentsStaging;

CREATE TABLE dbo.Practice_PaymentsStaging (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    InvoiceNumber VARCHAR(50),
    Amount DECIMAL(12,2),
    PaidAtUtc DATETIME2
);

INSERT INTO dbo.Practice_PaymentsStaging
    (InvoiceNumber, Amount, PaidAtUtc)
VALUES
    ('LAB-INV-2026-000001', 1000, SYSUTCDATETIME()),
    ('LAB-INV-2026-000002', 2000, SYSUTCDATETIME()),
    ('LAB-INV-2026-000003', 500, SYSUTCDATETIME());

SELECT *
FROM dbo.Practice_PaymentsStaging;

TRUNCATE TABLE dbo.Practice_PaymentsStaging;

SELECT COUNT(*) AS RowsAfterTruncate
FROM dbo.Practice_PaymentsStaging;
GO
