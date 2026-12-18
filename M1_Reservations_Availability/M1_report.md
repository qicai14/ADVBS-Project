# M1 report sections: Reservations and room availability

M1 sections for the group report, numbered as in the scaffold. Code is shown as SSMS screenshots; the SQL itself stays in `M1_objects.sql`, `M1_tests.sql`, `M1_queries.sql` and `M1_optimisation.sql`. Evidence below comes from a fresh build on SQL Server 2022 on 18 December 2026 (`results/`).

**Screenshots to take in SSMS** (each labelled "M1 Lim Qi Cai"; database in brackets):

1. Section 3.3: `STAY.hotel_id` column, `FK_STAY_HOTEL`, backfill, `trg_Stay_SyncHotel` and `sp_settriggerorder` in `M1_objects.sql` (GSHG).
2. Section 3.3: `M1_optimisation.sql` BEFORE query with its Messages (STATISTICS IO and TIME) and actual execution plan (GSHG_OPT).
3. Section 3.3: `M1_optimisation.sql` AFTER query with its Messages and actual execution plan, plus PASS O1a to O1c (GSHG_OPT).
4. Section 3.4: `CK_STAY_dates` and `CK_STAY_checkin_room` definitions in `M1_objects.sql` (GSHG).
5. Section 3.4: tests 7, 12a, 17a, 17b and 17c with their Messages output (GSHG).
6. Section 3.4: `trg_Stay_NoOverlap` through the Rule 2 block in `M1_objects.sql` (GSHG).
7. Section 3.4: test 3 typed without TRY/CATCH (Msg 50000 and Msg 3609), then test 4 accepted (GSHG).
8. Section 3.4: full `M1_tests.sql` Messages output, 25 PASS lines (GSHG).
9. Section 3.5: `dbo.StayRequest` type, procedure signature, one input check and the TRY/transaction block of `usp_CreateReservation` (GSHG).
10. Section 3.5: test 1 call with its output, plus SELECTs of the new RESERVATION, STAY and STAY_NIGHT rows before the rollback (GSHG).
11. Section 3.5: `fn_AvailableRooms` definition and test 16 output (GSHG).
12. Section 3.6.1: queries i to vii, each with the query text and the results grid (GSHG; seven screenshots).

## 2.5.1 M1: Duplicating foreign key attributes in 1:* relationships (Lim Qi Cai)

M1 uses the denormalisation strategy of duplicating foreign key attributes in a 1:* relationship to reduce joins. Connolly and Begg (2015) list it among five strategies for speeding up frequent or critical transactions.

In RESERVATION 1:* STAY, a reservation belongs to one hotel and has one STAY row per room. In the normalised design STAY has no hotel column, so any query that filters or groups stays by hotel has to join RESERVATION. M1 copies the hotel ID into STAY as a new column, `STAY.hotel_id`, with its own foreign key to HOTEL.

ROOM cannot supply the hotel for every stay. A stay's room is left empty until a room is assigned, as with the unassigned Deluxe room in test 1, and such a stay has no path to its hotel through ROOM. The textbook example of this strategy rests on the same point: a property with no staff allocated cannot reach its branch through Staff, so the branch number is copied onto the property (Connolly & Begg, 2015).

Two queries benefit directly. Query iv (most frequently booked category at a hotel) now reads STAY and ROOM_CATEGORY only, with no join to RESERVATION. Query vii (occupancy) groups room-nights sold by the hotel ID held on STAY. STAY is also the table M1 reads most often: room availability, the most-booked category, occupancy and the overlap check all read it.

Denormalisation makes implementation more complex and speeds up retrieval at the cost of slower updates (Ajayi et al., 2025; Connolly & Begg, 2015). Here it adds a transitive dependency, stay ID to reservation ID to hotel ID, so STAY is no longer in 3NF (Connolly & Begg, 2015), and the copy could drift from the hotel on the reservation. Two triggers stop that drift. `trg_Stay_SyncHotel` sets the copy from the stay's reservation every time a stay is inserted or updated, and it is set to fire before the other STAY triggers so that they already see the value. `trg_Reservation_SyncStayHotel` updates every stay of a reservation when that reservation moves to another hotel. The column has to be nullable, because the copy is filled by an AFTER trigger just after the row is written and a NOT NULL column would reject the row first. Stays that existed before the change were filled by a one-off update.

The trade-off is worth it here because the copy is written once, when the stay is created, and changes again only if a reservation moves hotel. The triggers handle every insert and update path, so no caller has to remember to set it (test 12a). With one write per stay against many reads, M1 accepts slower updates in exchange for faster reads (Ajayi et al., 2025). Section 3.3 measures the gain in the separate database `GSHG_OPT`.

## 2.6.1 M1 (Lim Qi Cai)

**Constraint 1:** `CK_STAY_dates`

| Item | Description |
|---|---|
| Purpose | Stop a stay that ends before, or at the same moment as, it starts. |
| Business rule | A stay has a check-in and a later check-out. |
| Table | STAY |
| Definition | `CHECK (scheduled_checkout > scheduled_checkin)`, added `WITH CHECK` so existing rows are validated too. |
| Inputs and outputs | None; it is evaluated for every row written by an INSERT or UPDATE. |
| Error raised | SQL Server's CHECK constraint violation naming `CK_STAY_dates`; the statement is rejected (test 7). |

**Constraint 2:** `CK_STAY_checkin_room`

| Item | Description |
|---|---|
| Purpose | Stop a guest being checked in without an assigned room, or a room being taken away from an in-house guest. |
| Business rule | A booking may wait for a room (`room_id` NULL), but a checked-in guest occupies a real room. The overlap trigger, `fn_AvailableRooms` and query i decide that a room is taken from `STAY.room_id`, so a checked-in stay with no room would leave its room looking free. |
| Table | STAY |
| Definition | `CHECK (actual_checkin IS NULL OR room_id IS NOT NULL)`, added `WITH CHECK`. |
| Inputs and outputs | None; it is evaluated for every row written by an INSERT or UPDATE. |
| Error raised | SQL Server's CHECK constraint violation naming `CK_STAY_checkin_room` (tests 17b and 17c). |

A CHECK constraint is enough for both rules because each compares columns of the same row (Connolly & Begg, 2015).

**Stored procedure:** `usp_CreateReservation`

| Item | Description |
|---|---|
| Purpose | Create a reservation for one or more rooms in a single call. |
| Business rule | A guest can book one or more rooms under one reservation, and a new reservation starts as Pending. |
| Inputs | `@hotel_id`, `@booker_id`, `@rate_plan_id`, and `@rooms`, a table-valued parameter of the user-defined type `dbo.StayRequest` with one row per room: `room_id` (NULL if not assigned yet), `category_id` (NULL to take the room's category), `checkin`, `checkout` and `accessible_requested` (default 0). |
| Outputs | `@reservation_id OUTPUT` (NULL on failure); return code 0 for success, 1 for failure. |
| Tables affected | Inserts into RESERVATION (status Pending), STAY (one row per room) and STAY_NIGHT (one row per night, with `rate_charged` taken from ROOM_RATE at booking time). |
| Checks before writing | Hotel, booker and rate plan exist; at least one room; every room booked for at least one full night, so check-out falls on a later date than check-in (a same-day 14:00 to 18:00 booking is rejected); at most 60 nights; each room has a `room_id` or a `category_id`; a given room belongs to the hotel and matches the requested category; an accessible request gets an accessible room; every night of every room has a rate for the hotel, category and rate plan. |
| Checks during the write | The STAY triggers fire on the insert: `trg_Stay_SyncHotel`, `trg_Stay_NoOverlap` and M5's `trg_Stay_BlockMaintenance`. Inside the transaction the procedure also checks that every night was priced. |
| Errors raised | `RAISERROR` at severity 16 with a specific message, for example "Room %d is not a room of hotel %d.", "Each room must be booked for at least one night (check-out on a later date than check-in)." or "No room rate is set for at least one night of this booking." An error inside the transaction is caught, the transaction is rolled back and the message is raised again as "Reservation not created: ...". |

The procedure validates its parameters first and returns early with RAISERROR, so a bad request never opens a transaction. The three INSERTs run inside `BEGIN TRY ... BEGIN TRANSACTION ... COMMIT`, and the CATCH block rolls back if `@@TRANCOUNT > 0`. The OUTPUT parameter, filled from `SCOPE_IDENTITY()`, returns the new reservation ID.

The procedure does not repeat the overlap check. That rule lives in the trigger, so it holds for every path that writes to STAY, including direct UPDATEs from other members' procedures. Tests 3, 6 and 8 use plain DML rather than the procedure for this reason.

**Function:** `fn_AvailableRooms`

| Item | Description |
|---|---|
| Purpose | Answer "which rooms of this hotel are free for these dates?" for any caller. |
| Business rules | Accessible rooms may only be assigned when available; rooms under maintenance cannot be assigned during the maintenance period; a room cannot hold overlapping active stays. |
| Inputs | `@hotel_id`, `@category_id` (NULL = any category), `@checkin_date`, `@checkout_date`, and `@as_of`, the reference date that decides whether an open maintenance job is overdue. |
| Output | A table: one row per free room (`room_id`, `room_no`, `category_id`, `max_occupancy`, `is_accessible`). |
| Logic | Same as query i: no overlapping active stay (status not Cancelled or NoShow) and no overlapping maintenance job. |

**Trigger:** `trg_Stay_NoOverlap`

| Item | Description |
|---|---|
| Purpose | Stop a room being double-booked. |
| Business rules | (1) A stay can only use a room of its reservation's hotel. (2) A room cannot be assigned to overlapping active stays. |
| Table and timing | STAY, AFTER INSERT, UPDATE. It returns at once unless `room_id`, `scheduled_checkin`, `scheduled_checkout`, `reservation_id` or `hotel_id` changed (`IF UPDATE(...)`; Microsoft, n.d.-b). |
| Inputs | The `inserted` rows. |
| Rule 1 check | Joins `inserted` to RESERVATION, ROOM and HOTEL and looks for a room whose hotel differs from the reservation's hotel. |
| Rule 2 check | Joins `inserted` to other STAY rows in the same room (`s.stay_id <> i.stay_id`) where neither reservation has status Cancelled or NoShow and `i.checkin < s.checkout AND s.checkin < i.checkout`. |
| Behaviour on violation | `ROLLBACK TRANSACTION` first, then `RAISERROR` with "Room %s (%s) is not a room of %s, the hotel of this reservation." or "Room %s at %s is already booked from %s to %s (stay %d)." |

The trigger rolls back before it raises the error. If a caller wraps the statement in TRY/CATCH, RAISERROR passes control straight to the caller's CATCH block, so a rollback placed after it would never run. With the rollback first, the bad row is always undone, even when a caller catches the error and forgets to roll back itself (test 14).

The trigger works on the whole `inserted` set. A multi-row INSERT is checked row by row, and one bad row rejects the whole statement (test 8). Because it runs AFTER the write, STAY already holds the new rows, so two new rows in the same statement are checked against each other (test 9). Overlap is strict: a guest checking out at 12:00 and the next guest checking in at 14:00 on the same day do not clash (test 4; reservations 1019 and 1020 in the test data).

This rule has to be a trigger. A CHECK constraint can reference only the columns of its own row, so business rules that span rows or tables are enforced by triggers, which fire automatically when the data changes (Connolly & Begg, 2015; Paton & Díaz, 1999). The overlap rule compares a new stay with other STAY rows and reads the status from RESERVATION, and the hotel rule reads ROOM and RESERVATION. A CHECK constraint can see none of these.

An AFTER trigger runs once the rows are written, so rejecting them means undoing work already done. An INSTEAD OF trigger would avoid that, but a table can have only one INSTEAD OF trigger per INSERT, UPDATE or DELETE (Microsoft, n.d.-b). M4 and M5 also have triggers on STAY, and AFTER lets all of them run.

Three smaller M1 triggers support the main one.

| Trigger | Fires on | What it does |
|---|---|---|
| `trg_Stay_SyncHotel` | AFTER INSERT, UPDATE on STAY | Sets `STAY.hotel_id` from the stay's reservation when it is missing or different (section 2.5.1). It is set to fire first (`sp_settriggerorder`), so the M1, M4 and M5 STAY triggers already see the value. |
| `trg_Reservation_SyncStayHotel` | AFTER UPDATE on RESERVATION | When a reservation's `hotel_id` changes, updates all of its stays. `trg_Stay_NoOverlap` then rejects the move if an assigned room belongs to the old hotel (test 12b). |
| `trg_Reservation_NoOverlapOnReactivate` | AFTER UPDATE on RESERVATION | A cancelled or no-show stay does not hold its room, so the room can be rebooked. If that reservation is later set back to an active status, its stays become active again without any STAY row changing, and `trg_Stay_NoOverlap` never fires. This trigger runs only when `status` changes from Cancelled or NoShow to another value, applies the same overlap test to that reservation's stays, and on a clash rolls back and raises "Reservation %d cannot be re-activated: ..." (tests 13a and 13b). The CANCELLATION or NO_SHOW row must be deleted first, because its foreign key on (`reservation_id`, `status`) blocks the status change. |

## 3.3 Optimisation Strategy Implementation - M1 (Lim Qi Cai)

The strategy from section 2.5.1 is implemented in `M1_objects.sql`: the column and its foreign key, a backfill of existing stays, `trg_Stay_SyncHotel` with `sp_settriggerorder` so it fires first, and `trg_Reservation_SyncStayHotel` for a reservation that moves hotel.

[SCREENSHOT: M1_objects.sql section 2 in SSMS: ALTER TABLE STAY ADD hotel_id, FK_STAY_HOTEL, the backfill UPDATE, trg_Stay_SyncHotel and the two sp_settriggerorder calls]

To measure the effect, the strategy was simulated in a separate database, as the lecturer asked: `GSHG_OPT` is a copy of the base database with about 2,000 generated past stays added (`sql/opt/00_create_opt_db.sql`, `sql/opt/01_volume_data.sql`), because an optimisation shows no effect on 10-20 demo rows. `M1_optimisation.sql` runs query iv (most-booked category at Kuala Lumpur, 2024-2026) in the normalised form, which needs the join to RESERVATION, then adds `STAY.hotel_id` with its sync triggers and runs the form that filters on `s.hotel_id` (section 3.6.1). The base database `GSHG` also keeps the column, because there it is the direct STAY to HOTEL link that removes the chasm trap in the design (`design/erd.md`) and M2, M4 and M5 use it.

`SET STATISTICS IO, TIME ON` gave the reads and times, and `SET SHOWPLAN_TEXT ON` the plans.

*Table 3.3.1: Query iv before and after the M1 optimisation (SQL Server 2022, `GSHG_OPT`, 1,974 stays, fresh build).*

| Measure | Before (normalised, joins RESERVATION) | After (reads `STAY.hotel_id`) |
|---|---|---|
| Result | Deluxe, 282 | Deluxe, 282 |
| Logical reads: STAY | 15 | 27 |
| Logical reads: RESERVATION | 16 | not read |
| Logical reads: ROOM_CATEGORY | 1,690 | 4 |
| Logical reads: total | 1,721 | 31 |
| CPU / elapsed time | 7 ms / 7 ms | 2 ms / 1 ms |
| Join operators in the plan | Hash Match (STAY to RESERVATION), then Nested Loops into ROOM_CATEGORY | 1 Nested Loops into ROOM_CATEGORY |
| Access to RESERVATION | Clustered Index Scan of `PK_RESERVATION` with predicate `hotel_id = 1` | none |
| Grouping | after the joins, by `category_name`: one ROOM_CATEGORY seek per joined stay | on STAY first, by `category_id`: one seek per category group |

[SCREENSHOT: GSHG_OPT, M1_optimisation.sql BEFORE query: Messages tab with STATISTICS IO and TIME, and the actual execution plan]

[SCREENSHOT: GSHG_OPT, M1_optimisation.sql AFTER query: Messages tab with STATISTICS IO and TIME, the actual execution plan, and PASS O1a to O1c]

Both versions return the same answer (`M1_optimisation.sql` checks this and prints PASS). Total logical reads fall from 1,721 to 31. The RESERVATION reads (16) disappear with the join. Most of the drop is in ROOM_CATEGORY: before, the plan joins STAY to RESERVATION and then looks up the category once for each of the 845 matching stays; after, every filter column is on STAY, so SQL Server groups STAY by `category_id` first and looks up only the four categories. The gain therefore comes from removing the join and from the simpler plan that removing it allows. STAY itself costs more pages after the change (15 to 27 reads): the new column and the backfill widen every row and split pages. That is part of the trade-off, with the sync triggers' extra write on every insert. Times are in milliseconds on 2,000 rows, so the reads are the main measure. Full output: `results/optimisation_query_iv.txt`.

## 3.4 Constraints and Triggers - M1 (Lim Qi Cai)

### Constraints `CK_STAY_dates` and `CK_STAY_checkin_room`

[SCREENSHOT: M1_objects.sql sections 1 and 1b in SSMS: the two ALTER TABLE STAY ... ADD CONSTRAINT statements]

Rejected (test 7): a stay whose check-out equals its check-in. Accepted (test 12a): a direct insert of a one-night stay passes the constraint, and `trg_Stay_SyncHotel` fills its hotel.

Accepted (test 17a): checking in stay 5020, which has room 201 assigned. Rejected (test 17b): checking in stay 5022 of reservation 1021, which has no room yet. Rejected (test 17c): setting `room_id` to NULL on stay 5010, whose guest checked in on 17 Oct 2026.

[SCREENSHOT: tests 7, 12a, 17a, 17b and 17c with their PASS lines, SSMS Messages tab]

### Trigger `trg_Stay_NoOverlap` (core)

[SCREENSHOT: trg_Stay_NoOverlap in M1_objects.sql, from CREATE OR ALTER TRIGGER through the Rule 2 SELECT (status NOT IN Cancelled, NoShow) and the ROLLBACK then RAISERROR block]

Rejected (test 3): reservation 1020 holds room 201 at Kuala Lumpur from 14 to 16 Feb 2027, and reservation 1019 holds it from 10 to 14 Feb. Moving 1020's check-in to 13 Feb would overlap 1019. Typed in SSMS without TRY/CATCH, the UPDATE gives Msg 50000 "Room 201 at GSHG Kuala Lumpur is already booked from 2027-02-10 14:00 to 2027-02-14 12:00 (stay 5020)." followed by Msg 3609 "The transaction ended in the trigger", which confirms that the trigger's rollback ended the transaction.

Accepted (test 4): a new booking of room 201 from 14:00 on 16 Feb 2027, two hours after 1020 checks out at 12:00 (reservation 1026).

[SCREENSHOT: test 3 typed without TRY/CATCH showing Msg 50000 and Msg 3609, then test 4 accepted, SSMS Messages tab]

### Test summary

`M1_tests.sql` runs 25 checks. Each runs in its own transaction, which is always rolled back so the shared test data does not change, and prints PASS or FAIL. Prices use the Kuala Lumpur Flexible rates from 1 July 2026: Standard RM 275.00, Deluxe RM 418.00 and Family RM 572.00 per night. All 25 passed (`results/M1_tests_output.txt`).

*Table 3.4.1: M1 test results.*

| # | Scenario | Object tested | Expected outcome | Result |
|---|---|---|---|---|
| 1 | Book room 101 (Standard, 2 nights), room 301 (Family, 3 nights) and an unassigned Deluxe room (2 nights) in one call | Procedure, sync trigger | Pending reservation, 3 stays, 7 nights, total RM 3,102.00, `hotel_id` filled on every stay | PASS (reservation 1024, RM 3,102.00) |
| 2 | Book room 201 for 11 to 13 Feb 2027 while reservation 1019 holds it 10 to 14 Feb | Procedure and overlap trigger | "already booked"; RESERVATION count unchanged | PASS |
| 3 | Move reservation 1020's check-in to 13 Feb 2027 | Overlap trigger on UPDATE | Rejected as "already booked" | PASS |
| 4 | Book room 201 from 14:00 on 16 Feb 2027, after 1020 checks out at 12:00 | Strict overlap rule | Accepted | PASS (reservation 1026) |
| 5 | Book Singapore room 201 over cancelled reservation 1014 (2 to 4 Jul 2026) | Active-stay rule | Accepted | PASS |
| 6 | Change stay 5020 (Kuala Lumpur) to a Singapore room | Hotel rule in trigger | Rejected as "is not a room of" | PASS |
| 7 | Insert a stay with check-out equal to check-in | `CK_STAY_dates` | Rejected by the constraint | PASS |
| 8 | Insert two stays in one statement, one free and one overlapping | Trigger, set-based | Whole statement rejected; STAY count unchanged | PASS |
| 9 | Book the same room twice with overlapping dates in one call | AFTER trigger sees both new rows | Rejected as "already booked" | PASS |
| 10 | Book across New Year 2028, after the rates end on 31 Dec 2027 | Procedure rate check | "No room rate"; nothing saved | PASS |
| 11 | Four bad requests: a room of another hotel, a room not in the requested category, an accessible request on a non-accessible room, and a same-day 14:00 to 18:00 stay | Procedure input checks | Four separate rejections, each with its own message | PASS (4 of 4) |
| 12a | Insert a stay without `hotel_id` | `trg_Stay_SyncHotel` | `hotel_id` set to 1 automatically | PASS |
| 12b | Move reservation 1019 to Singapore | `trg_Reservation_SyncStayHotel`, then overlap trigger | Rejected because its assigned room is in Kuala Lumpur | PASS |
| 13a | Set cancelled reservation 1014 back to Confirmed while 1005 used the same room | `trg_Reservation_NoOverlapOnReactivate` | Rejected as "cannot be re-activated" | PASS |
| 13b | Set cancelled reservation 1012 back to Confirmed (no clash) | `trg_Reservation_NoOverlapOnReactivate` | Allowed | PASS |
| 14 | Insert an overlapping stay inside a caller's TRY/CATCH that catches the error and does not roll back | Rollback-first order in the trigger | No open transaction afterwards and STAY count unchanged | PASS |
| 15 | Book KL room 202 over no-show reservation 1018 (20 to 22 Jun 2026) | Active-stay rule (NoShow) | Accepted | PASS |
| 16a-d | KL Deluxe 10 to 14 Feb 2027 as of 19 Oct 2026; the same as of 1 Nov 2026; KL Suite; accessible rooms of any category | `fn_AvailableRooms` | 202; none (202's job overdue); none (401 renovation); 102 | PASS (4 of 4) |
| 17a | Check in stay 5020 (room assigned) | `CK_STAY_checkin_room` | Accepted | PASS |
| 17b | Check in stay 5022 (no room assigned) | `CK_STAY_checkin_room` | Rejected by the constraint | PASS |
| 17c | Remove the room from checked-in stay 5010 | `CK_STAY_checkin_room` | Rejected by the constraint | PASS |

Tests 2, 8, 10 and 14 also compare row counts before and after, which shows that nothing was saved.

[SCREENSHOT: full M1_tests.sql output in GSHG, SSMS Messages tab, 25 PASS lines]

## 3.5 T-SQL Features (Stored Procedure and Function) - M1 (Lim Qi Cai)

M1's main T-SQL feature is the stored procedure `usp_CreateReservation` (functional description in section 2.6.1).

[SCREENSHOT: M1_objects.sql section 3: CREATE TYPE dbo.StayRequest, the procedure signature, the "at least one night" check and the BEGIN TRY / BEGIN TRANSACTION / INSERT RESERVATION / INSERT STAY / COMMIT / CATCH block]

Example call (test 1): three rooms at Kuala Lumpur in one call. Room ID 1 is room 101, room ID 5 is room 301, and the third row asks for any Deluxe room (category 2) without assigning one. The call created reservation 1024 with 3 STAY rows and 7 STAY_NIGHT rows, totalling RM 3,102.00 (2 x RM 275.00 + 3 x RM 572.00 + 2 x RM 418.00).

[SCREENSHOT: test 1 call and PASS line, with SELECTs of the new RESERVATION, STAY and STAY_NIGHT rows run before the rollback]

### Why a stored procedure

A booking writes to three tables: one RESERVATION row, one STAY row per room and one STAY_NIGHT row per night. The procedure wraps those writes in one transaction. Atomicity is the "all or nothing" property of a transaction: it is performed in its entirety or not at all (Haerder & Reuter, 1983). If the second room of a booking clashes with another stay, the trigger rolls back, and the first room's STAY row and the RESERVATION row are undone with it. Test 2 checks that the RESERVATION row count is unchanged after a rejected booking, and test 10 checks the same for a booking with an unpriced night.

The table-valued parameter makes one call per booking possible. A list of scalar parameters can only describe a fixed number of rooms, while the case study says a guest can book one or more rooms under a single reservation. `dbo.StayRequest` carries any number of rooms in one call, and the procedure inserts them with one set-based INSERT.

*Table 3.5.1: Alternatives to the stored procedure.*

| Alternative | Why M1 did not use it |
|---|---|
| The application sends the INSERTs itself | Every client would repeat the validation, pricing and transaction handling. A stored procedure keeps that logic in one place in the database, and stored procedures can improve query performance and reduce security gaps at the interface level (Hartono & Erfina, 2021). Running the logic inside the database also saves network round trips between the application and the server, which lowers latency (Hu et al., 2024). |
| One procedure call per room | Each call would be a separate transaction unless the caller wrapped them in one. If room 3 failed, rooms 1 and 2 would already be saved under a reservation the guest never completed, which breaks atomicity. |
| A user-defined function | A user-defined function cannot modify database state (Microsoft, n.d.-a), so it cannot insert the booking. The CREATE FUNCTION syntax also has no OUTPUT option for parameters (Microsoft, n.d.-a). The procedure uses an output parameter to return `@reservation_id`, alongside a return code (0 success, 1 failure) that the caller can branch on. |

### Function `fn_AvailableRooms`

Reading data is where a function fits. `fn_AvailableRooms` is an inline table-valued function: a single SELECT with the same availability logic as query i, which takes the hotel, an optional category, the dates and `@as_of`. A view cannot take parameters, and a procedure's result cannot be used inside another query, but a table-valued function can be joined, filtered and counted like a table. Test 16d filters its result with `WHERE is_accessible = 1` to list free accessible rooms, which is the brief's rule that accessible rooms may only be assigned when available. Because it is inline, SQL Server expands it into the calling query like a view. Query i keeps its own SQL because the brief asks for the query itself to be shown.

[SCREENSHOT: CREATE OR ALTER FUNCTION dbo.fn_AvailableRooms in M1_objects.sql, and test 16 with PASS 16a to 16d]

## 3.6.1 M1: Reservations and Room Availability (Lim Qi Cai)

Four rules run through all seven queries and are stated at the top of `M1_queries.sql`. An active stay is one whose reservation status is neither Cancelled nor NoShow. A confirmed reservation has status Confirmed only. A stay occupies the nights from its check-in date up to, but not including, its check-out date, so it overlaps a period when `checkin_date < period_end AND checkout_date > period_start`. Date-sensitive queries take a reference date `@as_of` (2026-10-19, the test data's "today") instead of `GETDATE()`, so their results do not depend on the day they are run. The results below are from the fresh build with the default parameters in the file (`results/M1_queries_output.txt`).

**(i)** Available rooms for a specified hotel, check-in date, check-out date and room category, excluding overlapping active reservations and maintenance periods.

[SCREENSHOT: query i with its DECLAREs (@hotel_id 1, 10 to 14 Feb 2027, Deluxe, @as_of 2026-10-19) and the results grid]

| hotel | room_no | category | max_occupancy | accessible |
|---|---|---|---|---|
| GSHG Kuala Lumpur | 202 | Deluxe | 2 | No |

The query lists rooms of the hotel and category that pass two `NOT EXISTS` subqueries: no overlapping active stay and no overlapping maintenance job. `NOT EXISTS` asks directly whether any clashing row exists, and unlike `NOT IN` it is not affected by NULLs. A maintenance job blocks its room from `start_date` to its effective end date, inclusive. That date is `actual_end_date` if the job is finished, otherwise `expected_end_date`; once the expected date is before `@as_of` with the job still open, the job has no end, because overdue work keeps the room out of service.

For Kuala Lumpur Deluxe rooms from 10 to 14 Feb 2027, only room 202 is listed, because reservation 1019 holds room 201. Room 202 has a maintenance job expected to end on 30 Oct 2026, after `@as_of`. With `@as_of` after 30 Oct 2026 and the job still open, it is overdue and room 202 drops out too (test 16b). The same query for Suite rooms on those dates returns no rows, because Suite room 401 is out of service for a planned renovation from 1 to 20 Feb 2027.

**(ii)** Reservation ID, guest name, room category, check-in and check-out dates for all confirmed reservations at a specified hotel.

[SCREENSHOT: query ii with @hotel_id 1 and the results grid]

| reservation_id | guest_name | room_category | room_no | check_in_date | check_out_date |
|---|---|---|---|---|---|
| 1019 | Grace Lee | Deluxe | 201 | 2027-02-10 | 2027-02-14 |
| 1020 | Ahmad Faizal bin Rahman | Deluxe | 201 | 2027-02-14 | 2027-02-16 |

The query joins RESERVATION, GUEST (the booker), STAY and ROOM_CATEGORY, filtered by hotel and `status = 'Confirmed'`. It returns one row per room, so a multi-room booking shows each room's dates. The category comes from `STAY.category_id`, which is known before a room is assigned. ROOM is LEFT JOINed, and an unassigned room shows "(not assigned)".

**(iii)** Every reservation with a textual description of its status.

[SCREENSHOT: query iii and the results grid (23 rows)]

The query returns 23 rows. One row per distinct description is shown here.

| reservation_id | hotel | booked_by | status | status_description |
|---|---|---|---|---|
| 1001 | GSHG Kuala Lumpur | Ahmad Faizal bin Rahman | Checked Out | Checked out: the stay is finished |
| 1009 | GSHG Kuala Lumpur | Ong Mei Ling | Checked In | Checked in: the guest is staying now |
| 1011 | GSHG Kuala Lumpur | Farah Nabila | Cancelled | Cancelled: the booking was called off |
| 1016 | GSHG Bangkok | Anan Wongsakul | NoShow | No-show: the guest did not arrive by the check-in deadline |
| 1019 | GSHG Kuala Lumpur | Grace Lee | Confirmed | Confirmed: rooms are held for the guest |
| 1021 | GSHG Kuala Lumpur | Rajesh Kumar | Pending | Pending: booking received, not yet confirmed |

A searched `CASE` turns each status into a sentence. A no-show is stored as its own status, NoShow, with a NO_SHOW subtype row holding the charge (the status is the subtype discriminator), so it gets its own `WHEN` branch. Reservations 1016 and 1018 are the two no-shows in the result. An `ELSE 'Unknown status'` catches any value outside the list.

**(iv)** Room category most frequently booked at a specified hotel during a given date range.

[SCREENSHOT: query iv with @hotel_id 1, 2026-01-01 to 2026-12-31, and the results grid]

| room_category | rooms_booked |
|---|---|
| Deluxe | 3 |

The query counts stays per category at the hotel whose nights fall in the date range. `TOP (1) WITH TIES` lists every category that shares first place, where plain `TOP (1)` would pick one of them arbitrarily. Bookings that were later cancelled are counted too, because the question is about demand and a cancelled booking still shows a guest wanted that category. The filter reads `STAY.hotel_id`, the M1 optimisation, so the query needs no join to RESERVATION (section 3.3).

**(v)** Number of confirmed reservations by hotel and room category with hotel subtotals and grand total (ROLLUP or CUBE).

[SCREENSHOT: query v and the results grid]

| hotel | room_category | confirmed_reservations |
|---|---|---|
| GSHG Kuala Lumpur | Deluxe | 2 |
| GSHG Kuala Lumpur | Hotel subtotal | 2 |
| GSHG Penang | Deluxe | 1 |
| GSHG Penang | Hotel subtotal | 1 |
| GSHG Singapore | Suite | 1 |
| GSHG Singapore | Hotel subtotal | 1 |
| All hotels | Grand total | 4 |

`GROUP BY ROLLUP (h.name, rc.category_name)` produces the detail rows, one subtotal per hotel and a grand total (Gray et al., 1997). ROLLUP leaves NULLs in the summary rows, and `GROUPING()` replaces them with the labels "Hotel subtotal", "All hotels" and "Grand total". The ORDER BY also uses `GROUPING()`, which puts each subtotal after its hotel's rows and the grand total last. CUBE would add category totals across all hotels, which the brief does not ask for, so ROLLUP was used.

The count is `COUNT(DISTINCT r.reservation_id)`. A reservation with rooms in two categories counts once in each category row but only once in its hotel subtotal. A plain `COUNT(*)` would count rooms instead of reservations and inflate the subtotals.

**(vi)** Hotels with no confirmed reservations for a specified month.

[SCREENSHOT: query vi with @month_start 2027-02-01 and the results grid]

| hotel_id | hotel | city |
|---|---|---|
| 4 | GSHG Bangkok | Bangkok |
| 3 | GSHG Singapore | Singapore |

The query selects from HOTEL with `NOT EXISTS` over confirmed stays that have at least one night in the month. Because it starts from HOTEL, a hotel with no reservations at all is still returned. The month runs from `@month_start` to the first day of the next month (exclusive), which works for months of any length. For February 2027, Kuala Lumpur (reservations 1019 and 1020) and Penang have confirmed stays, so only Bangkok and Singapore are returned.

**(vii)** Additional query: reservation demand.

M1's additional query reports the occupancy rate by hotel and month for a year. Occupancy rate is one of the standard measures of hotel performance, alongside average daily rate and revenue per available room (Pereira-Moliner et al., 2021). It shows how much of each hotel's room capacity was sold in each month.

[SCREENSHOT: query vii with @year 2026 and @as_of 2026-10-19, the results grid (48 rows) scrolled to the Kuala Lumpur rows]

The query returns 48 rows (4 hotels x 12 months). The Kuala Lumpur rows for 2026:

| hotel | month | room_nights_sold | room_nights_available | occupancy_pct |
|---|---|---|---|---|
| GSHG Kuala Lumpur | 2026-01 | 3 | 186 | 1.6 |
| GSHG Kuala Lumpur | 2026-02 | 0 | 168 | 0.0 |
| GSHG Kuala Lumpur | 2026-03 | 6 | 186 | 3.2 |
| GSHG Kuala Lumpur | 2026-04 | 0 | 180 | 0.0 |
| GSHG Kuala Lumpur | 2026-05 | 0 | 186 | 0.0 |
| GSHG Kuala Lumpur | 2026-06 | 0 | 180 | 0.0 |
| GSHG Kuala Lumpur | 2026-07 | 0 | 186 | 0.0 |
| GSHG Kuala Lumpur | 2026-08 | 0 | 186 | 0.0 |
| GSHG Kuala Lumpur | 2026-09 | 2 | 180 | 1.1 |
| GSHG Kuala Lumpur | 2026-10 | 4 | 165 | 2.4 |
| GSHG Kuala Lumpur | 2026-11 | 0 | 180 | 0.0 |
| GSHG Kuala Lumpur | 2026-12 | 0 | 186 | 0.0 |

The formula is:

- occupancy % = room-nights sold / room-nights available x 100
- room-nights sold = nights of active stays in the month, counted from STAY_NIGHT
- room-nights available = rooms x days in the month, minus the days rooms were under maintenance

Two recursive CTEs generate the 12 months and the 365 days of the year; `OPTION (MAXRECURSION 400)` raises SQL Server's default limit of 100 recursion levels so the day list can reach 365. `maintenance_days` lists each room and day under maintenance once (`SELECT DISTINCT`), using the same effective-end rule and `@as_of` as query i, so two jobs on the same room and day are not counted twice. `nights_sold` counts STAY_NIGHT rows by `STAY.hotel_id`. In October 2026, Kuala Lumpur has 165 room-nights available instead of 186 because of maintenance. LEFT JOINs keep months with no sales at 0%, and `NULLIF` avoids division by zero. The year filter is a date range rather than `YEAR(night_date)`, so an index on the date could be used.

## M1 input for group sections

### 1.3 Assumptions (M1)

- Active means any status except Cancelled and NoShow, so a Pending booking already holds its room while it waits for confirmation.
- "Confirmed" in queries ii, v and vi excludes Checked In and Checked Out reservations.
- A reservation counts for a period when any of its stays has a night in it.
- A no-show is stored as status NoShow plus a NO_SHOW row, so it frees the room.
- A guest is checked in only to an assigned room (`CK_STAY_checkin_room`).
- All money is in Malaysian ringgit (RM), the group's reporting currency, so totals across hotels in different countries can be compared.
- The guest named on a reservation is the booker.
- A booking covers at least one full night; same-day use of a room is not a reservation.

### 5. Conclusion (M1 limitations and possible improvements)

M1's objects support booking one or more rooms in a single atomic call, stop double-booking on every path that writes to STAY, list free rooms through a reusable function, and answer the seven reservation and availability queries. Its known limitations are:

- Overdue open maintenance keeps blocking the room with no end date. Queries i and vii and `fn_AvailableRooms` decide "overdue" against `@as_of`; live use passes today's date, so the same call can give a different answer on a later day.
- `trg_Reservation_NoOverlapOnReactivate` checks only stay overlaps. A clash with maintenance when a cancelled or no-show reservation is re-activated is M5's rule and is not checked by M1.
- Concurrency relies on SQL Server's default locking under READ COMMITTED (READ_COMMITTED_SNAPSHOT is off, the default). Exclusive locks are held until the transaction commits, so a second booking's trigger waits for the first booking's uncommitted STAY row. This was tested with two sessions booking room 102 for overlapping dates: the second booking waited about 6 seconds until the first committed, was then rejected as "already booked", and only one stay was saved. Locking does not prevent deadlocks (Eswaran et al., 1976); when one occurs, SQL Server rolls one of the transactions back.
- `STAY.hotel_id` is nullable (section 2.5.1), so the triggers, not the column definition, guarantee it is filled.
- The procedure accepts at most 60 nights per room. Its night generator builds up to 64 dates, so longer stays would need a larger generator.

### Appendix A (M1 scripts)

The full M1 code is submitted as four files, run after `sql/01_tables.sql` and `sql/02_data.sql`:

- `M1_Reservations_Availability/M1_objects.sql` (GSHG): `CK_STAY_dates`, `CK_STAY_checkin_room`, the `STAY.hotel_id` column with its backfill and sync triggers, the `dbo.StayRequest` type, `usp_CreateReservation`, `trg_Stay_NoOverlap`, `trg_Reservation_NoOverlapOnReactivate` and `fn_AvailableRooms`.
- `M1_Reservations_Availability/M1_tests.sql` (GSHG): the 25 checks summarised in Table 3.4.1.
- `M1_Reservations_Availability/M1_queries.sql` (GSHG): queries i to vii.
- `M1_Reservations_Availability/M1_optimisation.sql` (GSHG_OPT, after `sql/opt/00_create_opt_db.sql` and `sql/opt/01_volume_data.sql`): the before and after measurement in Table 3.3.1.

## References

Ajayi, W., Okesola, K. I., Nteziryayo, D., Odo, C., & Akpan, U. (2025). Relational database normalization vs denormalization: A performance perceptive. *Asian Journal of Electrical Sciences, 14*(2), 53-66. https://doi.org/10.70112/ajes-2025.14.2.4291

Connolly, T., & Begg, C. (2015). *Database systems: A practical approach to design, implementation, and management* (6th ed.). Pearson.

Eswaran, K. P., Gray, J. N., Lorie, R. A., & Traiger, I. L. (1976). The notions of consistency and predicate locks in a database system. *Communications of the ACM, 19*(11), 624-633. https://doi.org/10.1145/360363.360369

Gray, J., Chaudhuri, S., Bosworth, A., Layman, A., Reichart, D., Venkatrao, M., Pellow, F., & Pirahesh, H. (1997). Data cube: A relational aggregation operator generalizing group-by, cross-tab, and sub-totals. *Data Mining and Knowledge Discovery, 1*(1), 29-53. https://doi.org/10.1023/A:1009726021843

Haerder, T., & Reuter, A. (1983). Principles of transaction-oriented database recovery. *ACM Computing Surveys, 15*(4), 287-317. https://doi.org/10.1145/289.291

Hartono, N., & Erfina, E. (2021). Comparison of stored procedures on relational database management system. *Tech-E, 4*(2), 8-15. https://doi.org/10.31253/te.v4i2.529

Hu, G., Wang, Z., Tang, C., Shen, J., Dong, Z., Yao, S., & Chen, H. (2024). WeBridge: Synthesizing stored procedures for large-scale real-world web applications. *Proceedings of the ACM on Management of Data, 2*(1), 1-29. https://doi.org/10.1145/3639319

Microsoft. (n.d.-a). *CREATE FUNCTION (Transact-SQL)*. Microsoft Learn. Retrieved October 22, 2026, from https://learn.microsoft.com/en-us/sql/t-sql/statements/create-function-transact-sql

Microsoft. (n.d.-b). *CREATE TRIGGER (Transact-SQL)*. Microsoft Learn. Retrieved October 22, 2026, from https://learn.microsoft.com/en-us/sql/t-sql/statements/create-trigger-transact-sql

Paton, N. W., & Díaz, O. (1999). Active database systems. *ACM Computing Surveys, 31*(1), 63-103. https://doi.org/10.1145/311531.311623

Pereira-Moliner, J., Molina-Azorín, J. F., Tarí, J. J., López-Gamero, M. D., & Pertursa-Ortega, E. M. (2021). How do dynamic capabilities explain hotel performance? *International Journal of Hospitality Management, 98*, Article 103023. https://doi.org/10.1016/j.ijhm.2021.103023
