**<u>Lab Exercise 1</u>**

Based on DREAM HOME database, write SQL to answer the following
questions

1.  Show all the properties which is a flat or house, with 3 or 4 rooms
    and less than 600 rent

2.  Show all the branches located at London or Glasgow or Bristol or
    Aberdeen

3.  List all the staff who work at Glasgow Branch

4.  Count how many properties for rent which is a ‘Flat’

5.  Show all the properties for rent from Glasgow Branch, sort by type
    ascending, then sort by rent descending

6.  Count how many staff are there for EACH branch
    <span class="mark">(count, group by)</span>

7.  Show the viewing which do not have any comments

8.  Show the staff whose salary is more than the average salary of all
    staff

9.  Show the property which is not viewed by any client
    <span class="mark">(not exists / not in)</span>

10. Show the branch which has more than 2 properties for rent
    <span class="mark">(count, having, group by)</span>

11. Show the property which is viewed more than once
    <span class="mark">(count, having, group by)</span>

12. Insert values below into Client table

| clientNo | fname | lname  | telno         | preftype | maxrent |
|----------|-------|--------|---------------|----------|---------|
| CR33     | Ellen | Smith  | 0307-774-5602 | House    | 700     |
| CR18     | Kelly | Nelson | 0807-664-5362 | Flat     | 500     |

13. Change the maxrent value in the Client table for Ellen Smith, change
    to 600 <span class="mark">(update)</span>

14. Show the property with the cheapest rent
    <span class="mark">(min)</span>

15. Count how many properties owned by the owner named Carol (fname)
    Farrel (lname)

16. Insert values below into Registration table (it will generate error,
    why?)

| clientNo | branchNo | staffNo | datejoined |
|----------|----------|---------|------------|
| CR76     | B005     | SG5     | 1945-03-01 |

17. Delete the branch located at Aberdeen (it will generate error, why?)
