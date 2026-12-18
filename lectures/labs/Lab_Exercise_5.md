**<u>Lab Exercise 5 – <span class="mark">Stored Procedures</span></u>**

<u>Question 1</u>

Write a stored procedure (on the DreamHome database) that reads the
branch number entered by the user and displays the details of the staff
at that branch as well as the total number of properties handled by each
of those staff.

Include appropriate validation messages to alert the user if an invalid
branch number is given as the input. <span class="mark">(check
exists)</span>

Format for Stored Procedure Call is given below:

EXEC spStaffDetails ‘B005’

<span class="mark">Need to join 3 tables (staff, branch,
propertyForRent)</span>

<span class="mark">Need to use Count, group by</span>

<span class="mark">Need to use ‘If…Else’, if branch EXISTS then show
result, else print message</span>

<u>Sample output:</u>

| branchno | staffno | fname | lname | totalProperties |
|----------|---------|-------|-------|-----------------|
| B005     | SL21    | John  | White | 0               |
| B005     | SL41    | Julie | Lee   | 1               |
| B005     | SL42    | James | Brown | 0               |

<u>Question 2</u>

Write a stored procedure which takes <span class="mark">2 inputs</span>
and returned <span class="mark">2 outputs.</span>

When the user provide input such as rooms <span class="mark">is 5 and
rent is 200,</span> the server should query PropertyForRent table and
return the message: The property you look for is located at street
‘<span class="mark">18 Dale Dr’</span> and city is
<span class="mark">‘Glasgow’</span>.

<u>Question 3</u>

Write a stored procedure which takes client’s first name as input, then
return the comment of this client (from viewing table) for the
particular property which the client had viewed.

<span class="mark">Need to join 3 tables (client, viewing,
propertyForRent)</span>

Format for Stored Procedure Call is given below:

EXEC ClientComment ‘John’

Sample output:

<img
src="img/Lab_Exercise_5/media/image1.png"
style="width:5.625in;height:0.64108in" />
