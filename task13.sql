use LmsTrainingLab;
DROP TABLE IF EXISTS dbo.Practice_WebsiteCourses;

CREATE TABLE dbo.Practice_WebsiteCourses (
    CourseId INT PRIMARY KEY,
    Code VARCHAR(50) NOT NULL,
    Title NVARCHAR(300) NOT NULL,
    Credits DECIMAL(10,2) NOT NULL,
    IsVisible BIT NOT NULL,
    LastSyncedUtc DATETIME2 NOT NULL
);
GO



MERGE dbo.Practice_WebsiteCourses AS w
USING academic.Courses AS c
ON w.CourseId = c.Id

WHEN NOT MATCHED BY TARGET AND c.IsActive = 1 THEN
    INSERT (CourseId, Code, Title, Credits, IsVisible, LastSyncedUtc)
    VALUES (c.Id, c.Code, c.Title, c.CreditHours, 1, SYSUTCDATETIME())

WHEN MATCHED AND (
    (c.IsActive = 1 AND (
        w.Code <> c.Code
        OR w.Title <> c.Title
        OR w.Credits <> c.CreditHours
        OR w.IsVisible = 0
    ))
    OR
    (c.IsActive = 0 AND w.IsVisible = 1)
)
THEN
    UPDATE SET
        w.Code = c.Code,
        w.Title = c.Title,
        w.Credits = c.CreditHours,
        w.IsVisible = c.IsActive,
        w.LastSyncedUtc = SYSUTCDATETIME()

OUTPUT
    $action AS Action,
    inserted.CourseId,
    deleted.Title AS OldTitle,
    inserted.Title AS NewTitle,
    deleted.IsVisible AS OldVisible,
    inserted.IsVisible AS NewVisible;
