/\* Lab Exercise 3

Title: Integrity Enhancement Feature & Constraints

Database: DreamHome

\*/

--Q1

-- Required Data

-- Example, every member of staff must have an associated job position

-- (for example, Manager, Assistant, and so on)

ALTER TABLE Staff

ALTER column position varchar (50) Not Null

--Q2

-- Domain Constraints

-- example, the gender of a member of staff is either 'M' or 'F',

-- so the domain of the column gender of the Staff table is

-- a single character string consisting of either 'M' or 'F'

-- The column has a value that violates the constraint. Therefore,

-- WITH NOCHECK is used to prevent the constraint from being validated

-- against existing rows, and to allow for the constraint to be added.

ALTER TABLE Staff

ADD CONSTRAINT CK_gender check (gender = 'm' OR gender = 'f')

-- OR

ALTER TABLE Staff

ADD CONSTRAINT CK_gender check (gender in ('f','m'))

--Try executing this, it will generate an error

Insert into Staff values

('S02','Kelly','Lee','Clerk','A','15 November 2000', 20000, 'B005');

-- DROP CK_gender constraint

ALTER TABLE Staff

DROP CONSTRAINT CK_gender

--Q3

-- Entity Integrity

-- Defining Primary Key

-- use unique keyword

-- ADD Unique constraint to DOB column

ALTER TABLE Staff

ADD CONSTRAINT DOB_UNIQUE UNIQUE (dob)

--Q4

-- add new column with check constraint

ALTER TABLE staff

ADD status varchar(10)

constraint CK_status check (status in ('active','inactive'))

--Q5

-- add new "default" constraint for existing column position

-- Hint: the default value will be added when the user inserts new row
without providing a value for ‘position’ column

ALTER TABLE Staff

ADD CONSTRAINT DEF_job default 'manager' FOR Position

Select \* From staff;

--test the constraints

Insert into Staff (staffNo, fname, lname, gender, dob, salary,branchNo)
values

('S093', 'Helen', 'lenn', 'F','1 October 2000', '48573','B005');

--no value given for position column, therefore default value 'manager'
will be inserted

--Q6

-- Referential action

-- specified using ON UPDATE and ON DELETE subclauses:

-- NO ACTION, SET NULL, CASCADE, SET DEFAULT

-- the Two tables used are PrivateOwner and PropertyForRent

-- show all foreign keys information

SELECT \* FROM sys.foreign_keys

--Q6(a)

-- Add foreign key constraint with 'NO ACTION' option

-- Hint: no action meaning back to default mode

--the performed update or delete operation in the parent table will fail
with an error.

ALTER TABLE PropertyForRent

ADD constraint FK_NoAction foreign key (ownerNo) references
PrivateOwner(ownerNo)

ON DELETE NO ACTION ON UPDATE NO ACTION

-- now test the constraint, try to update or delete ownerNo in
PrivateOwner table

-- it should be denied if the ownerNo is used in PropertyForRent table

-- drop the constraint first to avoid conflict with next question

ALTER TABLE PropertyForRent

drop constraint \[FK_NoAction\]

--Q6(b)

-- Alter foreign key constraint with 'SET NULL' option

-- Hint: all the related rows in the child table will be set to NULL

ALTER TABLE PropertyForRent

ADD constraint FK_SetNull foreign key (ownerNo) references
PrivateOwner(ownerNo)

ON DELETE SET NULL ON UPDATE SET NULL

-- now test the constraint, try to update or delete ownerNo in
PrivateOwner table

-- the ownerNo in PropertyForRent table will be set to null

-- drop the constraint first to avoid conflict with next question

ALTER TABLE PropertyForRent

drop constraint \[FK_SetNull\]

--Q6(c)

-- Alter foreign key constraint with 'SET DEFAULT' option

-- Hint: all the related rows in the child table will be set to Default

-- Default value: is the auto value that will be inserted in the column
in case that the

-- user didn't fill it.

-- 1) first, the default value must be specificed

ALTER TABLE PropertyForRent

ADD CONSTRAINT DEF_ownerNo default 'CO87' FOR ownerNo

-- 2) set the referential action to Default on update and delete

ALTER TABLE PropertyForRent

ADD constraint FK_SetDefault foreign key (ownerNo) references
PrivateOwner(ownerNo)

ON DELETE SET DEFAULT ON UPDATE SET DEFAULT

-- now test the constraint, try to update or delete ownerNo in
PrivateOwner table

-- the ownerNo in PropertyForRent table will be set to default values
which is ‘CO87’

-- drop the constraint first to avoid conflict with next question

ALTER TABLE PropertyForRent

drop constraint \[FK_SetDefault\]

--Q6(d)

-- Alter foreign key constraint with 'CASCADE' option

-- Hint: all the related rows in the child table will be deleted

ALTER TABLE PropertyForRent

ADD constraint FK_Cascade foreign key (ownerNo) references
PrivateOwner(ownerNo)

ON DELETE CASCADE ON UPDATE CASCADE

-- now test the constraint, try to update or delete ownerNo in
PrivateOwner table

-- the ownerNo in PropertyForRent table will be updated / deleted

--Q7 Your Task

/\*

Write an Alter statement to add a foreign key constraint to

branchNo in staff&Registration&PropertyForRent tables.

When a branch is deleted from the branch table (such as B005),

then the branchNo in staff&Registration&PropertyForRent tables

will be set to a default value of B002 (assuming that branch B002 will
never be deleted)

\*/
