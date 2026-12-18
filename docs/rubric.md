# Rubric

The marking basis for the judge and for every slot spec. Sections 1-3 are copied word for word from `brief/assignment-brief.md` (itself extracted from `brief/ADVBS_Assignment Question.docx`); do not edit them except to re-copy from the brief. The brief has no band descriptors: the judge reports, per component, what is present, what is missing and the evidence (file:line).

## 1. Marks allocation (brief, "Assessment Criteria")

| CLO1 | Explain advanced database concepts related to database design and administration. (C2,PLO1) | Final Exam |
|---|---|---|
| CLO2 | Apply the concepts and techniques related to database such as: Transaction management, optimization strategies, database Security, and advanced database programming for a given scenario. (C3, PLO2) | Final Exam |
| CLO3 | Demonstrate the ability to create a database system using advanced database concepts for a given case study. (A3, PLO6) | Group Assignment |

| No | Component | Marks Allocated |
|---|---|---|
| 1 | Design  ER Model Constraints, stored procedure Triggers, optimisation Strategy | 30% |
| 2 | Implementation   Constraints Triggers Stored procedure Optimisation strategy SQL Queries | 50% |
| 3 | Project Presentation (system demo) | 20% |

## 2. Design and implementation requirements (brief)

### DESIGN

Develop an ERD to support GSHG’s activities. Show entities and relationships, followed by a logical design. Identify primary and foreign keys, cardinality, and optionality. The design must be in 3NF or higher unless denormalization is justified. Your model must support the business requirements above.

Document and justify your optimization strategy. Each of the five group members must produce one distinct optimization strategy. Explain the strategy. No SQL needed in this part.

Document the constraints in your system. Explain how they support the business rules and provide a functional description of the stored procedure and triggers. Each member must design one constraint, one stored procedure and one trigger.


### IMPLEMENTATION

- Implement your design and the optimization strategy.  You will be expected to demonstrate tables, referential integrity, appropriate test data, appropriate constraints and appropriate optimization techniques.  You will be expected to justify any mapping or denormalization issues.
- Implement the triggers and constraints for which you developed functional descriptions.  You must be able to explain and justify the constraints and triggers during the presentation. Triggers which function but which the group cannot explain will receive zero marks.  Some marks may be awarded for non-functioning constraints and triggers where the group can identify the issues.
- Each group member is required to create and use T-SQL feature (choose from: stored procedure; or function) to support a business requirement or enhance usability. One good quality example is sufficient, but you must be able to explain why and how you would use this feature and what benefits it offers compared to other possible implementation approaches. Features which function but which the group cannot explain will receive zero marks.  Some marks may be rewarded for features which are not fully functional, but where the group can explain the issues.
- Create the following queries – Groups must be able to explain the queries and justify the approach taken. Marks will be reduced where groups cannot explain how they have arrived at their solutions.

Each member's seven queries are listed under their slot in the brief (`### Member 1` onwards). Member 3 is dropped (O1), so the group delivers 28 queries (M1, M2, M4, M5 x 7).

## 3. Group-level requirements (brief)

- Submit individual personal reflection report about your work. Apart from your presentation and viva marks, personal reflection will be considered to measure the individual performance from both group and individual components. The personal reflection report should provide a comprehensive discussion of the system.  Students should be able to explain in detail the work that has been done and needs to fully discuss their roles and efforts in the project. Students should also highlight development of their own element of product which was then integrated by the team to compile a finished product.
- Include a workload matrix, providing details on the distribution of work amongst group members.  The workload matrix has to be agreed and signed off by ALL group members.
- Student required to submit softcopy of both your documentation and application.
- There will be a presentation session for each group to demonstrate their work. All group members must attend the demonstration.  Demonstration schedules will be shared later.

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
- **Submission:** one Word (or PDF) document per group plus a zip of all `.sql` files, through Moodle. Submission 3 Jan and presentation weeks of 4 and 11 Jan per 15 Oct 1:13 (superseded: Lim confirmed 10 Jan hand-in, 18 Dec; presentations may still start the week of 4 Jan).
- **Vocabulary he marks:** supertype/subtype, discriminator, disjoint/overlap, total/partial, fan trap, chasm trap, bridge entity, AFTER vs INSTEAD OF, shared (read) vs exclusive (write) lock; `SELECT` not "read", never `GRANT ALL`.
