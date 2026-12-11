use LmsTrainingLab;



IF OBJECT_ID('dbo.CoursePassMarkHistory', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CoursePassMarkHistory (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        CourseId INT NOT NULL,
        CourseCode VARCHAR(50),
        CourseTitle NVARCHAR(300),
        OldPassingScore DECIMAL(10,2),
        NewPassingScore DECIMAL(10,2),
        ChangedAtUtc DATETIME2 NOT NULL,
        ChangedBy SYSNAME NOT NULL
    );
END;

UPDATE academic.Courses
SET PassingScore = 70
OUTPUT
    inserted.Id,
    inserted.Code,
    inserted.Title,
    deleted.PassingScore,
    inserted.PassingScore,
    SYSUTCDATETIME(),
    SUSER_SNAME()
INTO dbo.CoursePassMarkHistory
    (CourseId, CourseCode, CourseTitle, OldPassingScore,
     NewPassingScore, ChangedAtUtc, ChangedBy)
WHERE Code LIKE 'DSAI-%'
  AND PassingScore <> 70;

SELECT *
FROM dbo.CoursePassMarkHistory;
GO



IF OBJECT_ID('dbo.AnnouncementsArchive', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.AnnouncementsArchive (
        Id BIGINT NOT NULL,
        SectionId BIGINT NULL,
        Title NVARCHAR(300) NULL,
        Body NVARCHAR(MAX) NULL,
        PublishedAtUtc DATETIME2 NULL,
        ExpiresAtUtc DATETIME2 NULL,
        CreatedByUserId BIGINT NULL,
        CreatedAtUtc DATETIME2 NULL,
        UpdatedAtUtc DATETIME2 NULL,
        Status TINYINT NULL,
        ArchivedAtUtc DATETIME2 NOT NULL
            DEFAULT SYSUTCDATETIME()
    );
END;

DELETE FROM communication.Announcements
OUTPUT
    deleted.Id,
    deleted.SectionId,
    deleted.Title,
    deleted.Body,
    deleted.PublishedAtUtc,
    deleted.ExpiresAtUtc,
    deleted.CreatedByUserId,
    deleted.CreatedAtUtc,
    deleted.UpdatedAtUtc,
    deleted.Status
INTO dbo.AnnouncementsArchive
    (Id, SectionId, Title, Body, PublishedAtUtc,
     ExpiresAtUtc, CreatedByUserId, CreatedAtUtc,
     UpdatedAtUtc, Status)
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());

SELECT *
FROM dbo.AnnouncementsArchive;
GO


