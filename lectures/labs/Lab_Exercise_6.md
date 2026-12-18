/\*

Lab Exercise 6

Title: Triggers

Database: DreamHome

\*/

-- Use DreamHome Database

USE Dreamhome

-- Q1

-- Create Domian constraint using trigger

CREATE TRIGGER ChkSal

ON STAFF

AFTER UPDATE --trigger will fire after an update is made on the staff
table

AS

SELECT \* FROM inserted

SELECT \* FROM Deleted

IF EXISTS ( SELECT salary FROM inserted WHERE Salary \>= 30000 )

BEGIN

PRINT 'Salary Must be Less than 30000'

ROLLBACK

END

--inserted is a temporary table created during the execution of the
trigger, to store the inserted data temporarily in-case this data is
needed for comparison or other purposes

--deleted is a temporary table created during the execution of the
trigger, to store the deleted data temporarily in-case this data is
needed for comparison or other purposes

-- Show Staff table details

SELECT \* FROM STAFF

-- Q2

-- Alter trigger to remove the rollback statement

ALTER TRIGGER ChkSal

ON STAFF

AFTER UPDATE

AS

IF EXISTS ( SELECT salary FROM inserted WHERE Salary \>= 30000 )

BEGIN

PRINT 'Salary Must be Less than 30000'

END

-- Use drop command to delete the trigger

-- Drop trigger to avoid conflict with other triggers below

DROP TRIGGER ChkSal

-- Q3

-- Create a trigger to ensure that the salary of a manager will not

-- exceed 30000

CREATE TRIGGER sal_pos_check

ON Staff

AFTER UPDATE

AS

IF EXISTS (SELECT \* FROM inserted WHERE position = 'manager' AND Salary
\> 30000)

BEGIN

PRINT 'Manager Salary must not exceed 30000'

ROLLBACK

END

-- test the trigger

-- Update Staff Susan's salary to be 28000 rather than 24000

-- Hint: the trigger will not fire because it didn't meet the criteria

UPDATE Staff

SET salary = 28000

WHERE Staffno = 'SG5' --this is a manager, can update because salary is
\<30000

UPDATE Staff

SET salary = 50000

Where staffno = 'SG37' --this is not a manager, so can update even
though salary is \>30000

-- Update Staff Susan's salary to be 35000 rather than 28000

-- Hint: the trigger will be fired and no action will happen as a result
of the

-- rollback statement

UPDATE Staff

SET salary = 35000

WHERE staffno = 'SG5' --this is a manager, cannot update because salary
is \>30000

-- Q4

-- get triggers information using sys.triggers

SELECT \* FROM sys.triggers

-- Q5

-- Using INSTEAD OF to Prevent Staff member from being deleted

CREATE TRIGGER STAFF_DEL1235

ON STAFF

INSTEAD OF DELETE

AS

BEGIN

SELECT \* FROM deleted --delete is a temporary table created during the
execution of the trigger to store the deleted data

RAISERROR('Staff Can''t be deleted', 16,10) --16 is the severity, 10 is
the state

END

-- cannot call deleted outside the trigger

-- deleted can only be called inside the trigger

SELECT \* FROM deleted

-- test the trigger

-- Use delete statement to delete staff 'SG5'

DELETE FROM Staff

WHERE staffno = 'SG5'

SELECT \* FROM Staff

-- Q6

-- Add column status to staff table to check If Staff is active or
Inactive

ALTER TABLE Staff

ADD status VARCHAR(10)

-- Drop trigger STAFF_DEL1235

-- Drop trigger to avoid conflict with other triggers

DROP TRIGGER STAFF_DEL1235

-- Q7

-- Create a new INSTEAD OF trigger to include the staff status

-- instead of deleting the staff, set the status to inactive

CREATE TRIGGER STAFF_DEL

ON STAFF

INSTEAD OF DELETE

AS

BEGIN

RAISERROR ('Staff cant''t be deleted. Staff

changed to inactive status.', 14, 11)

SELECT \* FROM deleted -- this statement to show the deleted records
stored in the deleted table

UPDATE Staff

SET status = 'Inactive'

FROM Staff AS s INNER JOIN deleted AS d

ON s.Staffno = d.Staffno

END

-- test the trigger

-- Delete the Staff who holds the staffno SG5

DELETE FROM Staff

WHERE Staffno = 'SG5'

SELECT \* FROM Staff

-- Try to show the deleted table info outside the trigger

-- this will fail since inserted/deleted is only accesssible inside the
trigger

SELECT \* FROM deleted

-- Q8

-- Create Audit Table ClientAudit

-- this will be used as a log record

CREATE TABLE ClientAudit

(

ClientNo VARCHAR(50) not null,

fname VARCHAR(50) ,

lname VARCHAR(50) ,

telno VARCHAR(50) ,

preftype VARCHAR(50),

maxrent INT,

InsDelDate DATE,

flag CHAR(1)

)

-- Create ClientAud trigger to save the inserted and deleted rows

-- from the Client table to the ClientAudit table

CREATE TRIGGER ClientAud

ON Client

AFTER INSERT, DELETE

AS

INSERT INTO ClientAudit

SELECT ClientNo, fname, lname, telno, preftype, maxrent , getdate(), 'I'
-- 'I' is a tag to represent inserted

FROM inserted

SELECT \* FROM inserted -- show the inserted table in the ‘Result’ tab

INSERT INTO ClientAudit

SELECT ClientNo, fname, lname, telno, preftype, maxrent , getdate(), 'D'
-- 'D' is a tag to represent deleted

FROM deleted

SELECT \* FROM deleted -- show the deleted table in the ‘Result’ tab

-- test the trigger

-- Insert new row to Client table

INSERT INTO Client

VALUES ('CR95','Alex', 'Max','01498-22222', 'House', 500)

-- check Client and ClientAudit table

Select \* from client

Select \* from ClientAudit

-- Delete the previously inserted record

DELETE FROM Client

WHERE Clientno = 'CR95'

-- Q9

-- this will be your homework

-- add a new column 'status' to PrivateOwner table

-- create an 'instead of' trigger

-- if someone attempt to delete a PrivateOwner,

-- disallow that then set its status to 'inactive'\
--modify Q7
