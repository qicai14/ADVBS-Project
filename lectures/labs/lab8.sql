--Lab Exercise 8


-- Q1) use system stored Procedure sp_addlogin to create logins under general database Security 
-- (logins folder)(PC --> Security --> Logins )
--Example

EXECUTE sp_addlogin @loginame =  'ali', @passwd = '1'

-- Q2) after logins created a user should be created under 
--    DreamHome --> Security --> Users. Try to login as ali.
use DreamHome

EXECUTE sp_adduser 'ali', 'ali'

-- Now u can login as ‘ali’ 
-- Follow the steps below to change the authentication mode

-- The picture in word
SELECT CASE SERVERPROPERTY('IsIntegratedSecurityOnly')
    WHEN 0 THEN 'Mixed Mode (SQL Server and Windows Authentication)'
    WHEN 1 THEN 'Windows Authentication Only'
END AS CurrentAuthenticationMode;


CREATE LOGIN Ali WITH PASSWORD = 'UserPass@1234';
USE DreamHome;
CREATE USER Ali FOR LOGIN Ali;

--Or re-start in ‘Services’ 

-- a new instance will be created under user ali 
-- However ali cannot access any table inside DreamHome
-- Therefore, need to grant access right below

-- Q3) Grant Select to ali to be able to view the staff table 
-- Go back to admin to execute statement below 
-- Note: If I want to give same privileges to other users in this case 
-- after (TO) add users separated by comma
GRANT SELECT 
ON staff
TO ali

-- refresh after executing
-- Test if ali can update staff table
-- need to execute this under user ali
update staff set fname = 'ken' where staffno ='SG5'


-- Q4) Grant update privileges on salary and fname columns only to ali 
-- Go back to admin to execute statement below 

GRANT UPDATE (salary, fname) 
ON staff
TO ali

-- Test if ali can update staff table
-- need to execute this under user ali

UPDATE staff
SET salary = 13000
WHERE staffNo = 'SA9'

UPDATE staff
SET fname = 'Ronald'
WHERE staffNo = 'SG14'

--try to update other column, it should be denied
UPDATE staff
SET lname = 'Smith'
WHERE staffNo = 'SG5'

--Q5) Admin revokes ali's select privilege. 
-- Go back to admin to execute statement below

REVOKE SELECT 
ON Staff
FROM ali

-- refresh after executing
--try to select a column, it should be denied
Select * from Staff

--try to update, it should be unsuccessful too, 
--because update cannot be done without select


-- Q6) revoke all privileges from ali
-- (admin --> ali)
-- Go back to admin to execute statement below
REVOKE ALL privileges
ON staff 
FROM ali

--so now cannot update, select, delete
--try to update staff, it should be denied
UPDATE staff
SET lname = 'Johnson'
WHERE staffNo = 'SL41'


-- The following steps are used to Create groups (Users who have the same privileges) 
-- Q7) Create (roles or groups) using sp_addrole stored procedure
-- DreamHome --> Security --> Roles --> Database roles
-- This is useful when u have many users, instead of granting access
-- one by one, u can just create role and add user to the role

EXECUTE sp_addrole @rolename = 'HR'

-- Q8) Grant SELECT, INSERT, UPDATE privileges to (HR group or role)
-- DreamHome --> Security --> Roles --> Database roles --> under securables 
-- notice the check boxes under grant

GRANT SELECT, INSERT, UPDATE
ON staff
TO HR


-- Q9) After creating roles sp_addrolemember stored procedure used to 
--    assign user to group/role. Check ali's privileges.

EXECUTE sp_addrolemember @rolename = 'HR' , @membername = 'ali'

--try SELECT, INSERT, UPDATE a row in staff table, it should be successful

--Your task, try to revoke select from HR, then test if Ali can insert / update staff table
