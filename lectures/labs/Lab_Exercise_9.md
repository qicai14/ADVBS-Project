--Lab Exercise 9 - Vertical Partitioning

Create Database DB_VerticalPartition;

Use DB_VerticalPartition;

--Q1. Create table EmployeeReports

--To create a table and insert large amount of data into it

CREATE TABLE EmployeeReports

(

ReportID INT IDENTITY (1,1) NOT NULL, --start with 1, auto increment by
1

ReportName VARCHAR (100),

ReportNumber VARCHAR (20),

ReportDescription VARCHAR (MAX),

CONSTRAINT EReport_PK PRIMARY KEY CLUSTERED (ReportID)

)

--Q2. Insert records into EmployeeReports table

--populate the table with 99999 rows of data

DECLARE @i INT

SET @i = 1

BEGIN TRAN

WHILE @i\<100000 --start the count at 1, loop till 100000

BEGIN

INSERT INTO EmployeeReports

(

ReportName,

ReportNumber,

ReportDescription

)

VALUES

(

'ReportName',

CONVERT (varchar (20), @i),

REPLICATE ('Report', 1000) --make the ReportDescription column large

)

SET @i=@i+1 --increment the count by 1

END

COMMIT TRAN

GO

--Q3. Check records in EmployeeReports

SELECT \* FROM EmployeeReports

--it will take some time to show the table since it's very big

--Q4. Execute query and check statistics

--u can also check the execution plan

--the execution plan can be 'on' or 'off', by default it's 'off'

SET STATISTICS IO ON

SET STATISTICS TIME ON

SELECT er.ReportID, er.ReportName, er.ReportNumber

FROM dbo.EmployeeReports er

WHERE er.ReportNumber LIKE '%33%' --u can write other queries to test
the performance

SET STATISTICS IO OFF

SET STATISTICS TIME OFF

--Q5. Partition EmployeeReport table vertically

--Partition the table by column (vertical)

CREATE TABLE ReportsDesc

( ReportID INT FOREIGN KEY REFERENCES EmployeeReports (ReportID),

ReportDescription VARCHAR(MAX),

CONSTRAINT PK_ReportDesc PRIMARY KEY CLUSTERED (ReportID)

)

CREATE TABLE ReportsData

(

ReportID INT NOT NULL,

ReportName VARCHAR (100),

ReportNumber VARCHAR (20), --exclude ReportDescription column

CONSTRAINT DReport_PK PRIMARY KEY CLUSTERED (ReportID))

--must include the PK in each of the partitioned table

--Q6. Insert the report ID, Name and Number only into ReportsData table

--Copy values from original table into partitioned table

INSERT INTO dbo.ReportsData

(

ReportID,

ReportName,

ReportNumber

)

SELECT er.ReportID,

er.ReportName,

er.ReportNumber

FROM dbo.EmployeeReports er

--no need to copy data into ReportsDesc table since we're not using it
to test the performance

--Q7. Re-execute Q4, now accessing ReportsData table and check
statistics

--or u can check the execution plan, then compare with Q4

SET STATISTICS IO ON

SET STATISTICS TIME ON

SELECT er.ReportID, er.ReportName, er.ReportNumber

FROM ReportsData er

WHERE er.ReportNumber LIKE '%33%'

SET STATISTICS IO OFF

SET STATISTICS TIME OFF

--other than statistics IO and execution plan

--u can also use 'time' as indicator
