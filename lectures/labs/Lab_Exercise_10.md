--Lab Exercise 10 - <span class="mark">Clustered Index</span>

--This exercise tests the effects of a clustered index on a given query.

--Q1. Create a Test database.

CREATE DATABASE DB_ClusteredIndex

USE DB_ClusteredIndex

GO

--Q2. Create the Sales table.

--create a large table to test the effectiveness of clustered index

--the effect of clustered index is not significant if the table is small

CREATE TABLE Sales(

ID INT IDENTITY(1,1), --start with 1, auto increment by 1

ProductCode VARCHAR(20),

Price FLOAT(53),

DateTransaction DATETIME);

--note that no PK is defined, therefore no clustered index created

--if a PK is defined, it will then be a clustered index by default

--Q3. The stored procedure inserts 200000 records into the Sales table.

--this is to create a large table

CREATE PROCEDURE InsertIntoSales

AS

SET NOCOUNT ON

BEGIN

DECLARE @PC VARCHAR(20)='A12CB'

DECLARE @Price INT = 50

DECLARE @COUNT INT = 0

WHILE @COUNT\<200000 --loop from 0 to 199999

BEGIN

SET @PC=@PC+CAST(@COUNT AS VARCHAR(20))

SET @Price=@Price+@COUNT

INSERT INTO Sales VALUES (@PC,@Price,GETDATE())

SET @PC='A12CB'

SET @Price=50

SET @COUNT+=1

END

END

--Q4. Execute the stored procedure (once only)

--this will take some time since the table is large

EXEC InsertIntoSales

--Q5. Check data in Sales table once stored procedure completes.

SELECT \* FROM Sales

--Q6. Set statistics IO and TIME on to check on query execution.

SET STATISTICS IO ON

SET STATISTICS TIME ON

SELECT \* FROM Sales WHERE ID=189923 --u can write a longer query
though, then the effects is more significant

SET STATISTICS IO OFF

SET STATISTICS TIME OFF

--Q7. Now create a clustered index on the ID column

CREATE CLUSTERED INDEX CL_ID ON SALES(ID);

--however the ID column is not a PK

--Q8. Execute the same query in Q6 above and compare the results.

--check the number of logical read

SET STATISTICS IO ON

SET STATISTICS TIME ON

SELECT \* FROM Sales WHERE ID=189923 --u can write a longer query
though, then the effects is more significant

SET STATISTICS IO OFF

SET STATISTICS TIME OFF
