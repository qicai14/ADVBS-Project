USE DreamHome;

SELECT * FROM PropertyForRent;
SELECT * FROM Client;
SELECT name FROM sys.triggers;

--Q1: Prevent rent above 1000
USE DreamHome;
GO
DROP TRIGGER IF EXISTS trg_PropertyForRent_RentLimit;
GO
CREATE Trigger trg_PropertyForRent_RentLimit
ON PropertyForRent
AFTER INSERT 
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE rent > 1000)
    BEGIN
        PRINT 'rent must not exceed 1000';
        ROLLBACK TRANSACTION;
    END
END;
GO

--Q2: Audit inserted and deleted PropertyForRent rows
CREATE TABLE PropertyForRentAudit
(
    propertyNo VARCHAR(4),
    street VARCHAR(50),
    city VARCHAR(50),
    postcode VARCHAR(50),
    type VARCHAR(50),
    rooms INT,
    rent INT,
    ownerNo VARCHAR(4),
    staffNo VARCHAR(4),
    branchNo VARCHAR(4),
    AuditDate DATETIME,
    ActionType CHAR(1)
);
GO

CREATE TRIGGER trg_PropertyForRent_Audit
ON PropertyForRent
AFTER INSERT, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO PropertyForRentAudit
    (
        propertyNo, street, city, postcode, type, rooms, rent,
        ownerNo, staffNo, branchNo, AuditDate, ActionType
    )
    SELECT
        propertyNo, street, city, postcode, type, rooms, rent,
        ownerNo, staffNo, branchNo, GETDATE(), 'I'
    FROM inserted
    UNION ALL
    SELECT
        propertyNo, street, city, postcode, type, rooms, rent,
        ownerNo, staffNo, branchNo, GETDATE(), 'D'
    FROM deleted;
END;
GO