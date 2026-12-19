# Rubric

The marking basis for the judge and for every slot spec. Sections 1-3 are copied word for word from `brief/ADVBS_Assignment Question.docx.md`, which is generated from the `.docx` (never use a hand-made brief). Do not edit them; re-copy from the brief. The brief has no band descriptors and no mention of window functions. The judge reports, per component, what is present, what is missing and the evidence (file:line). Section 4 onward is our own notes and must not contradict sections 1-3.

## 1. Marks allocation (brief: course outcomes and "Assessment Criteria")

<table>
<colgroup>
<col style="width: 8%" />
<col style="width: 78%" />
<col style="width: 13%" />
</colgroup>
<thead>
<tr>
<th style="text-align: center;">CLO1</th>
<th style="text-align: left;">Explain advanced database concepts related to database design and administration. (C2,PLO1)</th>
<th style="text-align: center;">Final Exam</th>
</tr>
</thead>
<tbody>
<tr>
<td style="text-align: center;">CLO2</td>
<td style="text-align: left;">Apply the concepts and techniques related to database such as: Transaction management, optimization strategies, database Security, and advanced database programming for a given scenario. (C3, PLO2)</td>
<td style="text-align: center;">Final Exam</td>
</tr>
<tr>
<td style="text-align: center;">CLO3</td>
<td style="text-align: left;"><p>Demonstrate the ability to create a database system using advanced database concepts for a given case study. (A3, PLO6)</p>
<table style="width:3%;">
<colgroup>
<col style="width: 2%" />
</colgroup>
<tbody>
<tr>
<td></td>
</tr>
</tbody>
</table></td>
<td style="text-align: center;">Group Assignment</td>
</tr>
</tbody>
</table>

**<u>Assessment Criteria</u>**

<table style="width:94%;">
<colgroup>
<col style="width: 6%" />
<col style="width: 62%" />
<col style="width: 23%" />
</colgroup>
<thead>
<tr>
<th><strong>No</strong></th>
<th><strong>Component</strong></th>
<th style="text-align: center;"><strong>Marks Allocated</strong></th>
</tr>
</thead>
<tbody>
<tr>
<td>1</td>
<td><p>Design</p>
<ol type="a">
<li><p>ER Model</p></li>
<li><p>Constraints, stored procedure</p></li>
<li><p>Triggers, optimisation Strategy</p></li>
</ol></td>
<td style="text-align: center;">30%</td>
</tr>
<tr>
<td>2</td>
<td><p>Implementation</p>
<ol type="a">
<li><p>Constraints</p></li>
<li><p>Triggers</p></li>
<li><p>Stored procedure</p></li>
<li><p>Optimisation strategy</p></li>
<li><p>SQL Queries</p></li>
</ol></td>
<td style="text-align: center;">50%</td>
</tr>
<tr>
<td>3</td>
<td>Project Presentation (system demo)</td>
<td style="text-align: center;">20%</td>
</tr>
</tbody>
</table>

## 2. Design and implementation requirements (brief)

**Requirements:**

1.  **DESIGN**

<!-- -->

1)  Develop an ERD to support GSHG’s activities. Show entities and relationships, followed by a logical design. Identify primary and foreign keys, cardinality, and optionality. The design must be in **3NF or higher** unless denormalization is justified. Your model must support the business requirements above.

2)  Document and justify your optimization strategy. **Each of the five group members must produce one distinct optimization strategy. Explain the strategy. No SQL needed in this part.**

3)  Document the constraints in your system. Explain how they support the business rules and provide a functional description of the stored procedure and triggers. **Each member must design one constraint, one stored procedure and one trigger.**

<!-- -->

2.  **IMPLEMENTATION**

<!-- -->

1)  Implement your design and the optimization strategy. You will be expected to demonstrate tables, referential integrity, appropriate test data, appropriate constraints and appropriate optimization techniques. You will be expected to justify any mapping or denormalization issues.

2)  Implement the triggers and constraints for which you developed functional descriptions. You must be able to explain and justify the constraints and triggers during the presentation. Triggers which function but which the group cannot explain will receive zero marks. Some marks may be awarded for non-functioning constraints and triggers where the group can identify the issues.

3)  Each group member is required to create and use T-SQL feature (choose from: stored procedure; or function) to support a business requirement or enhance usability. One good quality example is sufficient, but you must be able to explain why and how you would use this feature and what benefits it offers compared to other possible implementation approaches. Features which function but which the group cannot explain will receive zero marks. Some marks may be rewarded for features which are not fully functional, but where the group can explain the issues.

4)  Create the following queries – Groups must be able to explain the queries and justify the approach taken. Marks will be reduced where groups cannot explain how they have arrived at their solutions.

**<u>Member 1 — Reservations and room availability</u>**

1.  Show available rooms for a specified hotel, check-in date, check-out date, and room category. Exclude rooms with overlapping active reservations or maintenance periods.

2.  Show the reservation ID, guest name, room category, check-in date, and check-out date for all confirmed reservations at a specified hotel.

3.  Display every reservation with a textual description of its status.

4.  Identify the room category most frequently booked at a specified hotel during a given date range.

5.  Show the number of confirmed reservations by hotel and room category, including subtotals for each hotel and an overall grand total. Use ROLLUP or CUBE.

6.  Find hotels with no confirmed reservations for a specified month.

7.  Develop one additional query that provides useful information about reservation demand.

**<u>Member 2- Guests and room occupancy</u>**

1.  Show each guest’s ID, name, and total number of completed stays. Display the most frequent guests first.

2.  Show the names and ages of all guests assigned to a specified reservation and room.

3.  Find room assignments where the number of occupants reaches the room’s maximum occupancy.

4.  List reservations that include at least one child and at least one adult.

5.  Show the number of adults, children, and infants staying at each hotel on a specified date. Include a breakdown by hotel and age category, hotel subtotals, and a grand total. Use ROLLUP or CUBE.

6.  Show accessible rooms assigned to guests during a specified date range.

7.  Develop one additional query that provides useful information about guests or occupancy.

**<u>Member 3 -Room rates and optional services</u>**

1.  Show the regular nightly rate and the rate after a 10% promotional discount for Deluxe rooms at a specified hotel. Label the calculated columns clearly.

2.  List the optional services selected for a specified reservation, including quantity, charging basis, and calculated charge.

3.  Find optional services that have never been purchased.

4.  Show the total value of breakfast packages sold by each hotel during a specified month.

5.  Show optional-service revenue by hotel and service type, including hotel subtotals and an overall grand total. Use ROLLUP or CUBE.

6.  Find the five reservations with the highest optional-service charges during a specified date range.

7.  Develop one additional query that provides useful information about rates or services.

**<u>Member 4 — Changes, cancellations, and no-shows</u>**

1.  List reservations cancelled less than 48 hours before scheduled check-in, showing the applicable cancellation charge.

2.  Show the original and revised stay dates for reservations changed during a specified month.

3.  Find guests who have cancelled more than one reservation.

4.  Show the number of no-shows recorded at each hotel during a specified date range, sorted from highest to lowest.

5.  Show cancellation counts by hotel and month for a specified year, including hotel subtotals and a grand total. Use ROLLUP or CUBE. (7 marks)

6.  xxvii\. Identify the hotel with the highest cancellation rate for a specified year. State clearly how the rate is calculated.

7.  Develop one additional query that provides useful information about reservation changes, cancellations, or no-shows.

**<u>Member 5 — Billing, payments, and maintenance</u>**

1.  Show the room charges, service charges, discounts, payments, and outstanding balance for a specified reservation.

2.  List reservations that have been checked out but still have an outstanding balance.

3.  Show all rooms currently under maintenance, including the hotel name, room number, maintenance start date, and expected completion date.

4.  Find rooms with no completed stays during a specified date range.

5.  Show total payments received by hotel and payment method during a specified month, including hotel subtotals and an overall grand total. Use ROLLUP or CUBE.

6.  Identify the hotel with the highest revenue from completed stays in a specified quarter.

7.  Develop one additional query that provides useful information about billing, payments, or maintenance.


## 3. Group-level requirements (brief)

In this assignment you are required to:

- Form yourselves into groups of 5 students.

- Design, develop and implement a solution to a business problem.

- Implement the solution in either MS SQL Server.

- Document the solution as set out in the assignment requirements.

- Submit individual personal reflection report about your work. Apart from your presentation and viva marks, personal reflection will be considered to measure the individual performance from both group and individual components. The personal reflection report should provide a comprehensive discussion of the system. Students should be able to explain in detail the work that has been done and needs to fully discuss their roles and efforts in the project. Students should also highlight development of their own element of product which was then integrated by the team to compile a finished product.

- Include a workload matrix, providing details on the distribution of work amongst group members. The workload matrix has to be agreed and signed off by ALL group members.

- Student required to submit softcopy of both your documentation and application.

- **<span class="mark">Submission Date: 3<sup>rd</sup> January 2027</span>**

- There will be a presentation session for each group to demonstrate their work. All group members must attend the demonstration. Demonstration schedules will be shared later.

Note (ours, not from the brief): Member 3 is dropped (O1), so the group delivers 28 queries (M1, M2, M4, M5 x 7). The lecturer announced a 10 Jan 2027 hand-in in class (D1, P1); the brief prints 3 Jan 2027.

## 4. Lecture tips, 17 Nov 2026 (assignment tips lecture)

Paraphrased from the recording (`ADVBS-Assignment-Tips-17Nov-Lecture.wav`, whisper transcript); timestamps are start times. Rough audio: treat Medium items as needing confirmation.

| Time | Tip | Confidence |
|---|---|---|
| 00:00-00:05 | "10th of January" said twice, no context (D1: Lim confirmed 10 Jan hand-in, 18 Dec). | Low |
| 00:29-01:11 | Design part: show the ERD diagram only. No attribute-by-attribute explanation, no data dictionary, no table of attributes and data types. | High |
| 01:13-01:44 | Do not show the normalisation process; make sure the ERD is already normalised. Keep a one-line justification for any deliberate denormalisation (brief: 3NF unless justified). | High |
| 01:49-02:08 | One document per group, compiling everyone's work: ERD first, optimisation later. | High |
| 02:09-02:37 | Each member does at least one stored procedure and one trigger and may do more; a trigger can call a procedure and the reverse; members can work together. | High |
| 02:43-03:58 | The create-tables and insert-data script is shared, because everyone uses the same database. | High |
| 04:03-04:08 | Small changes to the shared tables while writing a procedure are fine. | Medium |
| 04:19-04:30 | Own procedures and triggers can be in separate `.sql` files. | High |
| 04:39-04:51, 06:37-06:57 | Optimisation is taught in labs 9 and 10; the optimisation work uses a "separate database" (confirmed 29 Oct 0:14:24; D13). | High |
| 05:00-05:36 | Test your own procedure and trigger: share the code, explain it, supply test data showing it working, and label your name in the document. | High |
| 05:39-06:05 | The seven queries are individual and plain SELECT and JOIN (plus the ROLLUP/CUBE the brief asks for in query 5). No procedures or triggers inside queries. Window functions are allowed but not required; he never named them (22 Oct 0:56). | High |
| 06:07-06:26 | With fewer than five members, choose any slots. Our four slots give **28 queries** (4 x 7), not 35 ("any four of five": 15 Oct, 22 Oct, 24 Nov). | High |

## Lecture recording tips

High-confidence points from the ten recorded lectures (24 Sep - 9 Dec) that bear on marking. Full table with timestamps, conflicts and open questions: `docs/lecture-tips.md`.

- **Explain everything.** Work that cannot be explained fails; he may ask for a live code change. Each member brings a laptop and runs their own database, procedure and trigger (22 Oct, 29 Oct, 24 Nov).
- **Marks are individual.** Even workload and good explanations give equal marks; inactive or weak members are marked down (24 Nov 1:12).
- **Procedure must do a task** (charge calculation, overlap check, no-show update); a plain `SELECT *` procedure scores zero (15 Oct 1:34:55). One procedure and one trigger per member, each different; constraints: at least one each, more earns more, including FK `ON DELETE`/`ON UPDATE` (29 Oct 0:02).
- **Every query must return rows**, or he assumes it is wrong. Queries are SELECT/JOIN only; query 5 uses ROLLUP or CUBE and each member must say which is better and why (22 Oct 0:52; 24 Nov 1:06). The 7th query is our own, useful to hotel management.
- **Design part:** ERD only, no dictionary or normalisation steps; constraint, procedure, trigger and optimisation are explained, no code. Show bridge entities for M:N, one/many marks on every line, no fan or chasm trap; the design must match the final system (24 Sep, 1 Oct, 29 Oct).
- **Implementation part:** screenshot code (not paste; Turnitin), add the SSMS database diagram, show test data and before/after results, label your name (29 Oct 0:07-0:11; 24 Nov 1:04).
- **Optimisation:** one strategy per member, all different (combine 1:1, duplicate non-key attribute or FK, repeating group of at most two, horizontal or vertical partition, index); built in a separate database to simulate it; prove it is faster and state the trade-off. Needs enough rows to show an effect (29 Oct 0:14, 0:23; 9 Dec 0:07-0:32).
- **Data:** about 10-15 rows per table (up to 20), varied: cancellations under 48 h, discounts, extra services, no-shows, refunds (15 Oct 1:27; 29 Oct 0:15).
- **Submission:** one Word (or PDF) document per group plus a zip of all `.sql` files, through Moodle. Hand-in 10 Jan 2027 (announced by the lecturer in class; D1, P1); presentations may start the week of 4 Jan.
- **Vocabulary he marks:** supertype/subtype, discriminator, disjoint/overlap, total/partial, fan trap, chasm trap, bridge entity, AFTER vs INSTEAD OF, shared (read) vs exclusive (write) lock; `SELECT` not "read", never `GRANT ALL`.
