-- Database: HW_DB
CREATE DATABASE HW_DB
ON 
-- PRIMARY FILEGROUP + MDF + 2 NDF FILES
PRIMARY (
    NAME = HW_DB_mdf,
    FILENAME = 'C:\SQLData\HW_DB.mdf',
    SIZE = 10MB,
    FILEGROWTH = 5MB
),
-- File 1 in PRIMARY FileGroup
(
    NAME = HW_file1,
    FILENAME = 'C:\SQLData\HW_file1.ndf',
    SIZE = 5MB,
    FILEGROWTH = 1MB
),
-- File 2 in PRIMARY FileGroup
(
    NAME = HW_file2,
    FILENAME = 'C:\SQLData\HW_file2.ndf',
    SIZE = 5MB,
    FILEGROWTH = 1MB
),

-- SECOND FILEGROUP: HW_FileGroup
-- with 2 NDF files
FILEGROUP HW_FileGroup
(
    NAME = HW_file3,
    FILENAME = 'C:\SQLData\HW_file3.ndf',
    SIZE = 5MB,
    FILEGROWTH = 1MB
),
(
    NAME = HW_file4,
    FILENAME = 'C:\SQLData\HW_file4.ndf',
    SIZE = 5MB,
    FILEGROWTH = 1MB
)
LOG ON
-- LOG FILES
(
    NAME = HW_log1,
    FILENAME = 'C:\SQLData\HW_log1.ldf',
    SIZE = 5MB,
    FILEGROWTH = 1MB
),
(
    NAME = HW_log2,
    FILENAME = 'C:\SQLData\HW_log2.ldf',
    SIZE = 5MB,
    FILEGROWTH = 1MB
);
GO


USE HW_DB;

-- TABLE: institutions
CREATE TABLE institutions (
    institution_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(150) NOT NULL,
    institution_type NVARCHAR(20) NOT NULL,
   
    CONSTRAINT CHK_institution_type CHECK (institution_type IN ('public', 'private'))
)
ON [PRIMARY];
GO

-- TABLE: departments
CREATE TABLE departments (
    department_id INT IDENTITY(1,1) PRIMARY KEY,
    institution_id INT NOT NULL,
    name NVARCHAR(150) NOT NULL,
    created_at DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (institution_id) REFERENCES institutions(institution_id)
)
ON [PRIMARY];
GO

-- TABLE: sections
CREATE TABLE sections (
    section_id INT IDENTITY(1,1) PRIMARY KEY,
    department_id INT NOT NULL,
    name NVARCHAR(150) NOT NULL,
    created_at DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (department_id) REFERENCES departments(department_id)
)
ON [PRIMARY];
GO


-- TABLE: employees
CREATE TABLE employees (
    employee_id INT IDENTITY(1,1) PRIMARY KEY,
    section_id INT NOT NULL,
    full_name NVARCHAR(150) NOT NULL,
    email NVARCHAR(150) UNIQUE,
    phone NVARCHAR(20),
    job_title NVARCHAR(100),
    created_at DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (section_id) REFERENCES sections(section_id)
)
ON [PRIMARY];
GO

-- TABLE: requests
CREATE TABLE requests (
    request_id INT IDENTITY(1,1) PRIMARY KEY,
    employee_id INT NOT NULL,  
    request_type NVARCHAR(20) NOT NULL,
    title NVARCHAR(200) NOT NULL,
    description NVARCHAR(MAX),
    statement NVARCHAR(MAX),
    status NVARCHAR(20) NOT NULL DEFAULT 'draft',
    created_at DATETIME DEFAULT GETDATE(),
    updated_at DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (employee_id) REFERENCES employees(employee_id),

    -- ENUM simulation
    CONSTRAINT CHK_request_type CHECK (request_type IN ('electronic', 'paper')),
    CONSTRAINT CHK_request_status CHECK (status IN ('draft', 'under_review', 'approved', 'rejected'))
)
ON [HW_FileGroup];
GO


-- TABLE: request_lifecycle
CREATE TABLE request_lifecycle (
    lifecycle_id INT IDENTITY(1,1) PRIMARY KEY,
    request_id INT NOT NULL,
    employee_id INT NOT NULL,
    opinion NVARCHAR(MAX) NOT NULL,
    decision NVARCHAR(20) NOT NULL,
    forwarded_to_employee_id INT NULL,
    created_at DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (request_id) REFERENCES requests(request_id),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
    FOREIGN KEY (forwarded_to_employee_id) REFERENCES employees(employee_id),

    -- ENUM simulation
    CONSTRAINT CHK_decision CHECK (decision IN ('approve', 'reject', 'forward'))
)
ON [HW_FileGroup];
GO
--  quation 4
SELECT request_id, title, status
FROM requests
WHERE employee_id = 10
  AND status = 'under_review';

USE HW_DB;
GO

CREATE NONCLUSTERED INDEX IX_requests_employee_status
ON requests (employee_id, status)
WITH (FILLFACTOR = 85)
ON [HW_FileGroup];
GO

SELECT *
FROM request_lifecycle
ORDER BY created_at;

CREATE CLUSTERED INDEX IX_request_lifecycle_created_at
ON request_lifecycle (created_at)
ON [HW_FileGroup];
GO

SELECT title, status, created_at
FROM requests
WHERE employee_id = 7;


CREATE NONCLUSTERED INDEX IX_requests_covering_employee
ON requests (employee_id)
INCLUDE (title, status, created_at)
ON [HW_FileGroup];
GO


SELECT full_name, email, job_title
FROM employees
WHERE section_id = 4;


CREATE NONCLUSTERED INDEX IX_employees_section_include
ON employees (section_id)
INCLUDE (full_name, email, job_title)
ON [PRIMARY];
GO


SELECT request_id, title
FROM requests
WHERE status = 'approved';


CREATE NONCLUSTERED INDEX IX_requests_approved_only
ON requests (status)
WHERE status = 'approved'
ON [HW_FileGroup];
GO


-- quation 5 

USE HW_DB;
GO

SELECT request_id, title, status
FROM requests WITH (INDEX (IX_requests_employee_status))
WHERE employee_id = 10
  AND status = 'under_review';
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO


SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


-- quation 6

SELECT request_id, title, status, created_at
FROM requests
WHERE employee_id = 10
  AND status = 'under_review'
ORDER BY created_at DESC;

USE HW_DB;
GO

SELECT TOP (5)
       request_id,
       title,
       status,
       created_at
FROM requests WITH (INDEX (IX_requests_employee_status))
WHERE employee_id = 10
  AND status = 'under_review'
ORDER BY created_at DESC;
GO


-- quation 7

CREATE NONCLUSTERED INDEX IX_requests_employee_only
ON requests (employee_id)
ON [HW_FileGroup];
GO

CREATE NONCLUSTERED INDEX IX_requests_status_only
ON requests (status)
ON [HW_FileGroup];
GO


SELECT request_id, title
FROM requests
WHERE employee_id = 6
  AND status = 'approved';
GO



-- quation 8
SELECT e.full_name, r.title, r.status
FROM employees e
JOIN requests r
  ON e.employee_id = r.employee_id;

  SELECT e.full_name, r.title, r.status
FROM employees e
INNER HASH JOIN requests r
  ON e.employee_id = r.employee_id;
GO

SELECT e.full_name, r.title
FROM employees e
JOIN requests r
  ON e.employee_id = r.employee_id;



SELECT e.full_name, r.title
FROM employees e
INNER MERGE JOIN requests r
  ON e.employee_id = r.employee_id;
GO


-- quation 9


SELECT request_id, title
FROM requests
WHERE employee_id = 6
  AND status = 'approved';

DECLARE @i INT = 1;

WHILE @i <= 100
BEGIN
    SELECT request_id, title
    FROM requests
    WHERE employee_id = 6
      AND status = 'approved';

    SET @i = @i + 1;
END;
GO


SELECT 
    OBJECT_NAME(i.object_id) AS TableName,
    i.name AS IndexName,
    s.user_seeks,
    s.user_scans,
    s.user_lookups,
    s.user_updates
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats s
    ON i.object_id = s.object_id
   AND i.index_id = s.index_id
WHERE OBJECTPROPERTY(i.object_id, 'IsUserTable') = 1
  AND OBJECT_NAME(i.object_id) = 'requests'
ORDER BY s.user_seeks DESC;
GO

DROP INDEX IX_requests_status_only
ON requests;
GO



-- quation 10

USE HW_DB;
GO

CREATE OR ALTER PROCEDURE Proc_Request_MassOperations
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @i INT = 1;

    WHILE @i <= 1000
    BEGIN
        INSERT INTO requests
        (
            employee_id,
            request_type,
            title,
            description,
            statement,
            status
        )
        VALUES
        (
            1,
            'electronic',
            CONCAT('Auto Request ', @i),
            'Generated for fragmentation test',
            'Statement text',
            'draft'
        );

        SET @i += 1;
    END;

    
    UPDATE TOP (1000) requests
    SET status = 'under_review',
        updated_at = GETDATE()
    WHERE status = 'draft';

  
    DELETE TOP (1000)
    FROM requests
    WHERE status = 'under_review';
END;
GO

SELECT 
    OBJECT_NAME(ps.object_id) AS TableName,
    i.name AS IndexName,
    ps.avg_fragmentation_in_percent,
    ps.page_count
FROM sys.dm_db_index_physical_stats
(
    DB_ID(),
    OBJECT_ID('requests'),
    NULL,
    NULL,
    'DETAILED'
) ps
JOIN sys.indexes i
    ON ps.object_id = i.object_id
   AND ps.index_id = i.index_id
ORDER BY ps.avg_fragmentation_in_percent DESC;
GO


ALTER INDEX ALL
ON requests
REBUILD
WITH (FILLFACTOR = 85);
GO

-- quation 11

USE HW_DB;
GO

SELECT 
    name AS FileName,
    size * 8 / 1024 AS Size_MB,
    FILEPROPERTY(name, 'SpaceUsed') * 8 / 1024 AS Used_MB,
    (size - FILEPROPERTY(name, 'SpaceUsed')) * 8 / 1024 AS Free_MB
FROM sys.database_files
WHERE name = 'HW_file3';
GO

DBCC SHRINKFILE (HW_file3, 3);
GO


SELECT 
    name AS FileName,
    size * 8 / 1024 AS Size_MB,
    FILEPROPERTY(name, 'SpaceUsed') * 8 / 1024 AS Used_MB,
    (size - FILEPROPERTY(name, 'SpaceUsed')) * 8 / 1024 AS Free_MB
FROM sys.database_files
WHERE name = 'HW_file3';
GO


ALTER INDEX ALL
ON requests
REBUILD;
GO

-- quation 12

--part 1
SELECT 
    i.name AS InstitutionName,
    d.name AS DepartmentName,
    e.full_name,
    r.title,
    r.status
FROM institutions i
JOIN departments d ON i.institution_id = d.institution_id
JOIN sections s ON d.department_id = s.department_id
JOIN employees e ON s.section_id = e.section_id
JOIN requests r ON e.employee_id = r.employee_id;
GO
 --part 2

SELECT 
    i.name AS InstitutionName,
    d.name AS DepartmentName,
    e.full_name,
    r.title,
    r.status
FROM institutions i
JOIN departments d ON i.institution_id = d.institution_id
JOIN sections s ON d.department_id = s.department_id
JOIN employees e ON s.section_id = e.section_id
JOIN requests r ON e.employee_id = r.employee_id
WHERE r.status = 'approved'
  AND i.institution_type = 'public';
GO
-- part 3
CREATE NONCLUSTERED INDEX IX_departments_institution
ON departments (institution_id);
GO

CREATE NONCLUSTERED INDEX IX_sections_department
ON sections (department_id);
GO

CREATE NONCLUSTERED INDEX IX_employees_section
ON employees (section_id);
GO

-- part 4

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO



-- quation 13
USE HW_DB;
GO

CREATE OR ALTER TRIGGER TR_requests_PrintOperation
ON requests
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- INSERT
    IF EXISTS (SELECT 1 FROM inserted)
       AND NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        PRINT 'adding by insert';
    END

    -- DELETE
    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        PRINT ' deleted by delete';
    END

    -- UPDATE
    IF EXISTS (SELECT 1 FROM inserted)
       AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        PRINT 'editing by update';
    END
END;
GO

INSERT INTO requests
(employee_id, request_type, title, status)
VALUES
(1, 'electronic', 'Test Trigger Insert', 'draft');
GO

UPDATE requests
SET status = 'approved'
WHERE request_id = 1;
GO

DELETE FROM requests
WHERE request_id = 1;
GO


-- quation 14

USE HW_DB;
GO

CREATE OR ALTER TRIGGER TR_requests_Prevent_Update_Delete
ON requests
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted
        WHERE status IN ('under_review', 'approved', 'rejected')
    )
    BEGIN
        RAISERROR (
            N'can"t update ',
            16,
            1
        );
        ROLLBACK TRANSACTION;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        UPDATE r
        SET 
            r.employee_id = i.employee_id,
            r.request_type = i.request_type,
            r.title = i.title,
            r.description = i.description,
            r.statement = i.statement,
            r.status = i.status,
            r.updated_at = GETDATE()
        FROM requests r
        JOIN inserted i
            ON r.request_id = i.request_id;
    END

    IF NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        DELETE r
        FROM requests r
        JOIN deleted d
            ON r.request_id = d.request_id;
    END
END;
GO

UPDATE requests
SET title = 'tring editing'
WHERE status = 'under_review';
GO


DELETE FROM requests
WHERE status = 'approved';
GO


UPDATE requests
SET title = 'can you update '
WHERE status = 'draft';
GO









