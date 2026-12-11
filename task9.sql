DROP TABLE IF EXISTS dbo.Practice_BigOrders;

CREATE TABLE dbo.Practice_BigOrders (
    Id INT IDENTITY(1,1)
        CONSTRAINT PK_Practice_BigOrders PRIMARY KEY,
    GroupCode INT NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    Payload CHAR(200) NOT NULL DEFAULT 'x'
);

INSERT INTO dbo.Practice_BigOrders (GroupCode, Amount)
SELECT
    value % 500,
    ABS(CHECKSUM(NEWID())) % 100000
FROM GENERATE_SERIES(1, 1000);

UPDATE STATISTICS dbo.Practice_BigOrders WITH FULLSCAN;

ALTER DATABASE LmsTrainingLab
SET AUTO_UPDATE_STATISTICS OFF;
INSERT INTO dbo.Practice_BigOrders (GroupCode, Amount)
SELECT
    value % 500,
    ABS(CHECKSUM(NEWID())) % 100000
FROM GENERATE_SERIES(1, 2000000);

SELECT COUNT(*) AS TotalRows
FROM dbo.Practice_BigOrders;

DROP TABLE IF EXISTS #Ranked;

SELECT
    Id,
    Amount,
    Payload,
    ROW_NUMBER() OVER (ORDER BY Amount) AS rn
INTO #Ranked
FROM dbo.Practice_BigOrders;


UPDATE STATISTICS dbo.Practice_BigOrders WITH FULLSCAN;

ALTER DATABASE LmsTrainingLab
SET AUTO_UPDATE_STATISTICS ON;


DROP TABLE IF EXISTS #Ranked;

SELECT
    Id,
    Amount,
    Payload,
    ROW_NUMBER() OVER (ORDER BY Amount) AS rn
INTO #Ranked
FROM dbo.Practice_BigOrders;

CREATE NONCLUSTERED INDEX IX_Practice_BigOrders_Amount
ON dbo.Practice_BigOrders (Amount)
INCLUDE (Id, Payload);

SELECT DISTINCT GroupCode
FROM dbo.Practice_BigOrders;

CREATE NONCLUSTERED INDEX IX_Practice_BigOrders_GroupCode
ON dbo.Practice_BigOrders (GroupCode);

SELECT DISTINCT GroupCode
FROM dbo.Practice_BigOrders;

DROP INDEX IX_Practice_BigOrders_GroupCode
ON dbo.Practice_BigOrders;

SELECT DISTINCT Id
FROM dbo.Practice_BigOrders;