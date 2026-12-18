# M1 viva and demo sheet (Lim Qi Cai, M1: Reservations and room availability)

Not report text. Snippets 1-5 were run on the Docker build (18 Dec 2026) and gave the expected results below. Line numbers refer to the files as committed on `lim/slot-specs` (18 Dec 2026); re-check them if the files change.
Files: `M1_objects.sql` (objects), `M1_tests.sql` (24 checks), `M1_queries.sql` (i-vii), `M1_optimisation.sql` (GSHG_OPT), `results/` (saved outputs).

## 0. Before the demo (on your own laptop)

1. Build everything in this order (or run `scripts/verify.ps1`, which does it and must exit 0):
   `sql/01_tables.sql` -> `sql/02_data.sql` -> `sql/opt/00_create_opt_db.sql` -> `sql/opt/01_volume_data.sql` -> `M1_optimisation.sql` -> `M1_objects.sql` -> other `M#_objects.sql` -> `sql/04_base_tests.sql` -> `M#_tests.sql`.
   GSHG_OPT must be built before `M1_objects.sql` touches GSHG: `00_create_opt_db.sql` refuses if `STAY.hotel_id` already exists (`sql/opt/00_create_opt_db.sql:37-38`).
2. Run `M1_tests.sql` once: 24 PASS lines, no FAIL (`results/M1_tests_output.txt`).
3. Open four query tabs: A = demo snippets below (GSHG), B = `M1_queries.sql`, C = `M1_optimisation.sql`, D = `M1_objects.sql` (to point at code).
4. Turn on Include Actual Execution Plan (Ctrl+M) in tab C only.
5. Do not book room 202 (KL Deluxe) live. Its maintenance job (expected end 30 Oct 2026, `sql/02_data.sql:475`) is overdue in real time. M1 code uses the fixed `@as_of = 2026-10-19`, but a maintenance trigger that uses `GETDATE()` (M5, if built that way) would reject it.

## 1. Three-minute demo script (base GSHG unless stated)

Every snippet runs inside `BEGIN TRAN ... ROLLBACK`, so the seed data never changes and the demo can be repeated.

| # | Time | Run | What it shows | Expected |
|---|---|---|---|---|
| 1 | 0:00 | Snippet 1 (constraint) | `CK_STAY_dates` rejects check-out = check-in; `CK_STAY_checkin_room` rejects checking in a stay with no room | Msg 547 naming `CK_STAY_dates`, then Msg 547 naming `CK_STAY_checkin_room` |
| 2 | 0:25 | Snippet 2 (trigger) | `trg_Stay_NoOverlap` rejects moving 1020 onto 1019's nights; same-day back-to-back accepted | Msg 50000 "Room 201 at GSHG Kuala Lumpur is already booked from 2027-02-10 14:00 to 2027-02-14 12:00 (stay 5020)." + Msg 3609 "The transaction ended in the trigger. The batch has been aborted." |
| 3 | 0:55 | Snippet 3 (SP happy path) | `usp_CreateReservation` books 3 rooms in one call; RESERVATION Pending, 3 STAY rows with `hotel_id` = 1, 7 STAY_NIGHT rows | return code 0, total RM 3,102.00 (2 x 275 + 3 x 572 + 2 x 418) |
| 4 | 1:25 | Snippet 4 (SP error path) | Overlapping booking through the procedure: trigger fires inside the procedure's transaction and itself rolls back (ROLLBACK before RAISERROR, so @@TRANCOUNT is 0); the RAISERROR then jumps to CATCH, whose `IF @@TRANCOUNT > 0` skips the rollback and re-raises the wrapped message; nothing saved | "Reservation not created: Room 201 at GSHG Kuala Lumpur is already booked ..."; RESERVATION count unchanged |
| 5 | 1:45 | Snippet 5 (function) | `fn_AvailableRooms` used like a table; `@as_of` changes the answer; filtered with WHERE | 202; then 0 rows; then 102 |
| 6 | 2:05 | Tab B: query i (`M1_queries.sql:34-61`), v (`:152-163`), vi (`:171-183`) | availability, ROLLUP subtotals, NOT EXISTS | i: 202 only. v: 7 rows (KL 2, Penang 1, Singapore 1, grand total 4). vi: GSHG Bangkok, GSHG Singapore |
| 7 | 2:30 | Tab C: whole `M1_optimisation.sql` (GSHG_OPT) | before/after for query iv; plans and STATISTICS IO/TIME | Both Deluxe 282. Logical reads about 1,721 -> 31, CPU about 7 ms -> 2 ms; PASS O1a-O1c |

Snippet 1 (constraints):

```sql
USE GSHG;
BEGIN TRAN;
INSERT INTO STAY (reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout)
VALUES (1019, 1, 1, '2027-05-01 14:00', '2027-05-01 14:00');          -- CK_STAY_dates
GO
UPDATE STAY SET actual_checkin = '2027-03-01 15:00' WHERE stay_id = 5022; -- 1021 has no room yet
ROLLBACK;
```

Snippet 2 (trigger; no TRY/CATCH on purpose, so the raw messages show). Keep the `GO` lines: a rollback inside a trigger aborts the rest of its batch.

```sql
SELECT stay_id, reservation_id, room_id, scheduled_checkin, scheduled_checkout FROM STAY WHERE room_id = 3;  -- before
GO
BEGIN TRAN;
UPDATE STAY SET scheduled_checkin = '2027-02-13 14:00' WHERE stay_id = 5021;   -- overlaps 1019
GO
IF @@TRANCOUNT > 0 ROLLBACK;
SELECT stay_id, scheduled_checkin FROM STAY WHERE stay_id = 5021;              -- after: unchanged, 2027-02-14 14:00
```

Then say: back-to-back (out 12:00, in 14:00 the same day) is allowed, because the predicate is strict (`M1_objects.sql:343-344`; test 4).

Snippet 3 (procedure, happy path; show the rows, then roll back):

```sql
BEGIN TRAN;
DECLARE @rooms dbo.StayRequest, @rid INT, @rc INT;
INSERT INTO @rooms (room_id, category_id, checkin, checkout, accessible_requested) VALUES
    (1,    NULL, '2027-04-01 14:00', '2027-04-03 12:00', 0),   -- room 101 Standard, 2 nights
    (5,    NULL, '2027-04-01 14:00', '2027-04-04 12:00', 0),   -- room 301 Family, 3 nights
    (NULL, 2,    '2027-04-01 14:00', '2027-04-03 12:00', 0);   -- any Deluxe, not assigned yet
EXEC @rc = usp_CreateReservation 1, 24, 1, @rooms, @rid OUTPUT;
SELECT @rc AS return_code, @rid AS reservation_id;
SELECT * FROM RESERVATION WHERE reservation_id = @rid;
SELECT * FROM STAY WHERE reservation_id = @rid;
SELECT s.stay_id, sn.night_date, sn.rate_charged FROM STAY s JOIN STAY_NIGHT sn ON sn.stay_id = s.stay_id
WHERE s.reservation_id = @rid ORDER BY s.stay_id, sn.night_date;
ROLLBACK;
```

Snippet 4 (procedure, error path):

```sql
SELECT COUNT(*) AS reservations_before FROM RESERVATION;
GO
DECLARE @rooms dbo.StayRequest, @rid INT;
INSERT INTO @rooms (room_id, checkin, checkout) VALUES (3, '2027-02-11 14:00', '2027-02-13 12:00');
EXEC usp_CreateReservation 1, 1, 1, @rooms, @rid OUTPUT;
SELECT @rid AS reservation_id;                                -- NULL
GO
SELECT COUNT(*) AS reservations_after FROM RESERVATION;       -- same as before
```

If time allows, a validation error that never opens a transaction: change the dates to `'2027-12-30 14:00', '2028-01-02 12:00'` and room 1 -> "No room rate is set for at least one night of this booking." (test 10).

Snippet 5 (function):

```sql
SELECT * FROM dbo.fn_AvailableRooms(1, 2, '2027-02-10', '2027-02-14', '2026-10-19');   -- 202
SELECT * FROM dbo.fn_AvailableRooms(1, 2, '2027-02-10', '2027-02-14', '2026-11-01');   -- none: 202's job now overdue
SELECT * FROM dbo.fn_AvailableRooms(1, NULL, '2027-02-10', '2027-02-14', '2026-10-19')
WHERE is_accessible = 1;                                                               -- 102
```

## 2. Likely questions and answers

1. **Why is the overlap rule a trigger and not a CHECK constraint?**
   A CHECK sees only the columns of its own row. Overlap compares the new stay with other STAY rows and reads the status from RESERVATION (`M1_objects.sql:289-290`, `:331-344`). The date rule only compares two columns of one row, so that one is a CHECK (`:22-29`).

2. **Why AFTER and not INSTEAD OF?**
   Three reasons, strongest first. (a) AFTER runs once the rows are in STAY, so one join of `inserted` to STAY also catches two new rows in the same statement clashing with each other (`M1_objects.sql:292-294`, `:337`; test 9, `M1_tests.sql:178-194`). An INSTEAD OF trigger would have to check `inserted` against itself and against the table separately. (b) INSTEAD OF replaces the statement, so the trigger must re-issue the INSERT/UPDATE itself, copying every column list; it breaks silently when a column is added, and multi-row UPDATEs are awkward to re-issue. AFTER leaves the DML alone. (c) Constraints (`CK_STAY_dates`, FKs) are checked before AFTER triggers fire, so the trigger only ever sees rows that are already valid. The W6 cost (work done then undone) is paid only when a booking is rejected, which is rare. Minor point: a table allows only one INSTEAD OF trigger per action, while SyncHotel, NoOverlap and the M4/M5 triggers all sit on STAY as AFTER triggers with a set order (`:100-101`).

3. **Why ROLLBACK before RAISERROR?**
   If the caller wraps the statement in TRY/CATCH, RAISERROR jumps straight to the caller's CATCH, so a rollback placed after it would never run (`M1_objects.sql:295-297`, `:323-329`). Test 14 proves a careless caller cannot keep the double booking (`M1_tests.sql:315-328`). Msg 3609 in the demo is SQL Server reporting that the trigger ended the transaction.

4. **What counts as an overlap? Why is same-day back-to-back allowed?**
   `a.checkin < b.checkout AND b.checkin < a.checkout`, strict (`M1_objects.sql:13-15`, `:343-344`). Check-out 12:00 and next check-in 14:00 do not satisfy it (test 4; reservations 1019 and 1020 in the seed).

5. **Why do cancelled and no-show stays not block the room?**
   An active stay is one whose reservation is not Cancelled and not NoShow (`:11-12`, `:340-341`). A no-show releases the room (D6). Tests 5 and 15 book over a cancelled and a no-show stay.

6. **Is the trigger multi-row safe?**
   Yes. It joins the whole `inserted` set; `TOP (1)` only picks one clash for the message (`:331-343`). One bad row rejects the whole statement, valid rows included (test 8, `M1_tests.sql:158-174`).

7. **Why a second trigger on RESERVATION?**
   Un-cancelling a reservation changes only `RESERVATION.status`; no STAY row changes, so `trg_Stay_NoOverlap` never fires. `trg_Reservation_NoOverlapOnReactivate` checks only reservations going from Cancelled/NoShow to active (`M1_objects.sql:357-376`, `:398-402`; test 13). The CANCELLATION row must be deleted first because its FK on `(reservation_id, status)` blocks the status change.

8. **What does `usp_CreateReservation` do that plain INSERTs do not?**
   One call books any number of rooms through the table-valued parameter `dbo.StayRequest` (`:148-154`) and writes RESERVATION, STAY and STAY_NIGHT in one transaction: all or nothing (`:233-271`). It prices every night from ROOM_RATE at booking time (`:247-260`) and returns the new ID through an OUTPUT parameter (`:238`). A procedure was chosen over a function because a function cannot insert into tables.

9. **Why validate before the transaction, and why the count check inside it?**
   Bad input fails fast with a clear message and never opens a transaction (`:170-230`). The count check (`:262-269`) catches a rate that changed between the check and the insert: the INSERT uses an inner join to ROOM_RATE, so a missing rate would silently drop a night.

10. **Why does the procedure not check overlaps itself?**
    The rule lives in the trigger, so it holds for every path that writes STAY, including other members' procedures and direct UPDATEs (`:140-141`, `:240`). Tests 3, 6 and 8 use plain DML for this reason.

11. **Why an inline table-valued function and not a view or a procedure?**
    A view cannot take parameters; a procedure's result cannot be joined, filtered or counted inside a SELECT. Inline (one SELECT) means SQL Server expands it into the calling query like a view (`:432-436`). Snippet 5 filters it with WHERE.

12. **Why `@as_of` and not `GETDATE()`?**
    Open maintenance whose expected end is before "today" is overdue and blocks the room with no end date (`:468-470`). With `GETDATE()` the same call gives different answers on different days; `@as_of` makes the demo reproducible. Live use passes `CAST(GETDATE() AS DATE)` (`:422-424`).

13. **Why denormalise with `STAY.hotel_id`? You said optimisation is in a separate database.**
    W10 "duplicating FK attributes in 1:*": query iv reads STAY without joining RESERVATION (`M1_objects.sql:50-61`). Cost: redundancy and an extra write; two sync triggers keep it equal (`:81-120`). It is nullable because an AFTER trigger fills it just after the insert (`:56-57`). It stays in base GSHG because it is also the direct STAY-HOTEL relationship against the chasm trap (a stay has no room until assigned), and M2/M4/M5 use it. The measurement is done in GSHG_OPT (D13; `M1_optimisation.sql:16-21`).

14. **Most of your gain is ROOM_CATEGORY reads (1,690 -> 4). Why?**
    Before, the plan joins STAY to RESERVATION and then seeks ROOM_CATEGORY once per matching stay (845 stays). After, every filter column is on STAY, so SQL Server groups STAY by `category_id` first and seeks only the four categories. The gain is the removed join plus the simpler plan it allows. STAY reads go up (15 -> 27) because the new column widens the rows (`results/optimisation_query_iv.txt`; `M1_report.md` Table 3.3.1).

15. **Query v: why ROLLUP and not CUBE? Why COUNT(DISTINCT)?**
    ROLLUP gives detail, a subtotal per hotel and a grand total, which is what the brief asks. CUBE would add category totals across all hotels, which it does not ask for. COUNT(DISTINCT) counts a reservation with rooms in two categories once in its hotel subtotal. GROUPING() labels the summary rows and orders them (`M1_queries.sql:146-163`).

Spare questions:

- `sp_settriggerorder`: `trg_Stay_SyncHotel` fires first so the other STAY triggers see `hotel_id` filled (`M1_objects.sql:99-101`). Because it updates STAY, other AFTER UPDATE triggers on STAY must act only when their own columns change (`IF UPDATE(col)`, as at `:307-309`).
- Query vii recursion: the `days` CTE recurses 364 times for a year, above the default limit of 100, hence `OPTION (MAXRECURSION 400)` (`M1_queries.sql:209-213`, `:247`).
- `CK_STAY_checkin_room`: availability is decided from `STAY.room_id`, so a checked-in stay with no room would leave its room looking free (`M1_objects.sql:33-47`; test 17).
- FK action of `FK_STAY_HOTEL`: stated as `ON DELETE NO ACTION ON UPDATE NO ACTION` (`M1_objects.sql:70`, same as `M1_optimisation.sql:57-58`): a hotel that has stays cannot be deleted, so history is protected.
- Concurrency: default READ COMMITTED. The first booking's exclusive lock on its new STAY row is held to commit, so a second overlapping booking waits, then is rejected (two-session test in `M1_report.md`, section 5 input).

## 2b. Hard follow-ups (strict-review gaps)

1. **The night generator makes only 64 rows. Why is the cap 60, and what if the cap is raised?**
   `STAY_NIGHT` rows come from `TOP (nights)` over an 8 x 8 cross join of `VALUES`, i.e. at most 64 rows (`M1_objects.sql:252-256`). The procedure rejects stays over 60 nights (`:188-190`), so the tally is always big enough, with a small margin. If the cap is raised above 64 without a bigger tally, `TOP` silently returns only 64 nights; the count check (`:266-270`) then finds fewer STAY_NIGHT rows than nights and rolls the booking back, so it fails safe, but with a misleading "rates changed" message. Raising the cap therefore means changing two places: the cap at `:189` and the tally at `:254-255` (for example a third `CROSS JOIN` for 512 rows). The cap is procedure-only: a direct `INSERT INTO STAY` of 400 nights is accepted (Drill 3 adds the CHECK that closes this).

2. **Why `IF NOT EXISTS (SELECT 1 FROM inserted)` and not `IF @@ROWCOUNT = 0`?**
   A trigger fires once per statement even when the statement touches zero rows, so an early exit is needed (`:88`, `:306`). `@@ROWCOUNT` is fragile: it must be read as the very first statement, because `SET <option>` (including the `SET NOCOUNT ON` at `:87`, `:305`) resets it to 0, and for MERGE it counts all actions together. `inserted` is the actual set of changed rows, so the test cannot be broken by moving a line. The RESERVATION triggers use `IF NOT UPDATE(...) RETURN` (`:112`, `:382`); on a zero-row update their joins to `inserted` simply return nothing. Note `UPDATE(col)` is TRUE for any statement that names the column, even if no value changes, which is why the `inserted` check comes first at `:306`.

3. **Does `trg_Stay_SyncHotel`'s UPDATE make the STAY triggers fire again?**
   Yes, one level down. SyncHotel (set 'First', `:100-101`) runs an UPDATE on STAY (`:90-95`). That nested UPDATE fires the AFTER UPDATE triggers on STAY again: `trg_Stay_NoOverlap` passes its guard because `UPDATE(hotel_id)` is TRUE (`:307-308`), so a new stay is checked twice (once for the INSERT, once for the nested UPDATE). Same result, small extra cost. SyncHotel does not re-fire itself because the database option `RECURSIVE_TRIGGERS` is OFF (the default), which blocks only direct recursion; and even if it did, its `WHERE s.hotel_id IS NULL OR s.hotel_id <> r.hotel_id` (`:95`) would update zero rows and `:88` would exit. Nesting is allowed by the server option `nested triggers` (default 1, limit 32 levels). If a DBA set it to 0, the nested check would not run, but the outer firing of NoOverlap still checks the INSERT/UPDATE, so the rule still holds. `trg_Reservation_SyncStayHotel` (`:114-118`) is the same pattern from RESERVATION: moving a reservation's hotel updates STAY, which fires NoOverlap's rule 1 and rejects the move if an assigned room is in the old hotel (`:105`, `:314-329`).

4. **Can two bookings deadlock, or double-book the same room?**
   - Locking READ COMMITTED (the SQL Server default, and what we tested): booking A's INSERT holds an X lock on its new STAY row until commit. Booking B's trigger reads STAY for room clashes (`:335-344`), hits A's locked row and waits; after A commits, B sees it and is rejected. If both have inserted before either trigger reads, each waits for the other's row: a deadlock. SQL Server picks a victim (Msg 1205) and rolls it back; through the procedure the CATCH (`:275-281`) reports "Reservation not created: ...", and the client can retry. No double booking either way. `IX_STAY_room_dates` (`sql/01_tables.sql:397`) keeps the read to one room's rows, so unrelated bookings do not block each other.
   - READ_COMMITTED_SNAPSHOT ON (default on Azure SQL Database): the trigger reads the last committed version and does not see A's uncommitted row, so A and B both commit. The strict review reproduced this: two overlapping stays on room 102. This is a real gap; we assume the on-premises default.
   - Fix: add `WITH (UPDLOCK, HOLDLOCK)` to the STAY reads in both overlap triggers (`STAY s` at `:337`, `STAY s2` at `:394`). HOLDLOCK takes serializable key-range locks on the room's index range, so B must wait for A and then sees A's row. `READCOMMITTEDLOCK` on the same reads also works. `SET TRANSACTION ISOLATION LEVEL SERIALIZABLE` in the procedure fixes only bookings made through it, not direct DML. A unique index cannot do it here: `STAY_NIGHT` has no `room_id` (PK `(stay_id, night_date)`, `sql/01_tables.sql:169-176`), cancelled and no-show stays keep their nights, and a filtered index cannot refer to RESERVATION.status. It would need `room_id` and an "active" flag copied into STAY_NIGHT and kept in sync, and it would enforce a night-level rule, not the 12:00/14:00 times.

5. **Instead of two sync triggers, why not a composite FK with `ON UPDATE CASCADE`?**
   Alternative: `UNIQUE (reservation_id, hotel_id)` on RESERVATION and `FOREIGN KEY (reservation_id, hotel_id) REFERENCES RESERVATION (reservation_id, hotel_id) ON UPDATE CASCADE` on STAY. That is declarative: no trigger code, and the DBMS guarantees the copy matches. We kept triggers because (a) the copy would have to be supplied on every INSERT (the procedure and M4/M5 insert STAY without it), whereas SyncHotel fills it; (b) a composite FK is not checked when any column is NULL, so with the nullable `hotel_id` (`:64-65`) a NULL copy would pass unchecked, the same weakness our nullable column already has; (c) STAY already has `FK_STAY_RESERVATION ... ON DELETE CASCADE`, and a second cascading path to the same table may be refused (Msg 1785). Honest answer: it is the cleaner option if `hotel_id` were made NOT NULL and every writer supplied it.

6. **Can you log rejected bookings in an audit table?**
   Not inside the same transaction: the trigger's `ROLLBACK TRANSACTION` (`:325`, `:348`, `:406`) undoes everything since the outermost BEGIN TRAN, so a log row inserted before it is lost too. Two ways that work: (a) insert the log row in the trigger after the ROLLBACK and before the RAISERROR; statements after a rollback inside a trigger still run and are not undone (they run outside the rolled-back transaction); or (b) log in the procedure's CATCH (`:275-281`), after `IF @@TRANCOUNT > 0 ROLLBACK`, so the INSERT runs in its own autocommit transaction. (b) only covers bookings through the procedure; (a) covers every path. A table variable also survives a rollback, which is another way to carry details out.

7. **Known limitation: `fn_AvailableRooms` and the trigger use different grains.**
   The function takes DATE parameters and compares `CAST(... AS DATE)` (`:446-447`, `:463-464`); the trigger compares full DATETIMEs (`:343-344`). With the standard 14:00 check-in and 12:00 check-out they agree. With non-standard times they can disagree: a late check-out at 15:00 on 5 June makes the function show the room free for the night of 5 June, but a 14:00 booking that night is rejected by the trigger; an early check-in at 10:00 on 5 June does the same for the night of 4 June. So the function can list a room that then fails to book. Safe direction: the trigger is the rule, so a double booking is never stored; the user just gets an error. Fix: either pass times into the function and compare DATETIMEs, or make the trigger night-based by casting to DATE, and state one rule in the report.

## 3. Live-modify drills

Run each inside `BEGIN TRAN ... ROLLBACK` when testing. After any edit to `M1_objects.sql`, re-run the whole file (it is rerunnable), then `M1_tests.sql`.

**Drill 1. "Make the trigger also block assigning a non-accessible room to an accessible request."**
The procedure checks this at booking (`M1_objects.sql:209-214`), but a later direct UPDATE of `room_id` or `accessible_requested` is not checked.
- Lines 307-308: add `OR UPDATE(accessible_requested)` to the column guard.
- After line 329 (end of Rule 1), insert:

```sql
    -- Rule 3: an accessible request needs an accessible room.
    IF EXISTS (SELECT 1 FROM inserted i JOIN ROOM rm ON rm.room_id = i.room_id
               WHERE i.accessible_requested = 1 AND rm.is_accessible = 0)
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('An accessible room was requested, but the assigned room is not accessible.', 16, 1);
        RETURN;
    END;
```

- Re-test: `BEGIN TRAN;` then (new batch after `GO`) `UPDATE STAY SET accessible_requested = 1 WHERE stay_id = 5020;` -> rejected (room 201 is not accessible); then `IF @@TRANCOUNT > 0 ROLLBACK;`. Then `UPDATE STAY SET room_id = 2, category_id = 1, accessible_requested = 1 WHERE stay_id = 5022` inside a transaction is accepted (room 102 is accessible and free).

**Drill 2. "Require a 3-hour cleaning gap between stays in the same room."**
- Lines 343-344: change to

```sql
      AND  i.scheduled_checkin < DATEADD(HOUR, 3, s.scheduled_checkout)
      AND  s.scheduled_checkin < DATEADD(HOUR, 3, i.scheduled_checkout);
```

- Make the same change in `trg_Reservation_NoOverlapOnReactivate`, lines 401-402 (`s1`/`s2`).
- Re-test: run `M1_tests.sql`. Test 4 (out 12:00, in 14:00 the same day) now prints FAIL, which is the expected effect. With 2 hours instead of 3, test 4 still passes.

**Drill 3. "Add a constraint: a stay can be at most 60 nights."**
Today this is only a procedure check (`M1_objects.sql:188-190`), so a direct INSERT can bypass it.

```sql
ALTER TABLE STAY WITH CHECK
    ADD CONSTRAINT CK_STAY_max_nights
    CHECK (DATEDIFF(DAY, CAST(scheduled_checkin AS DATE), CAST(scheduled_checkout AS DATE)) <= 60);
```

- Re-test: `BEGIN TRAN; INSERT INTO STAY (reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout) VALUES (1019, 1, 1, '2027-05-01 14:00', '2027-07-01 12:00'); IF @@TRANCOUNT > 0 ROLLBACK;` -> Msg 547 naming `CK_STAY_max_nights` (61 nights). `WITH CHECK` also validates existing rows; the longest seed stay is 4 nights, so it creates cleanly.
- To keep it, add a `DROP CONSTRAINT IF EXISTS` line before it, like `:27`.

**Drill 4. "New reservations should start as Confirmed, and allow at most 14 nights."**
- Line 238: `N'Pending'` -> `N'Confirmed'`.
- Lines 189-190: `> 60` -> `> 14` and the message to `'A stay can be at most 14 nights.'`.
- Re-test: snippet 3 now shows status Confirmed. Test 1 prints FAIL because it expects Pending (`M1_tests.sql:39`); update that line to `N'Confirmed'`. A booking of room 1 for 2027-05-01 to 2027-05-20 (19 nights) now gives "A stay can be at most 14 nights."
- Note: a Confirmed booking is still active, so overlap behaviour does not change.

**Drill 5. "Show the category name in the function's result."**
- Lines 453-455: change to

```sql
    SELECT rm.room_id, rm.room_no, rm.category_id, rc.category_name, rm.max_occupancy, rm.is_accessible
    FROM   ROOM rm
    JOIN   ROOM_CATEGORY rc ON rc.category_id = rm.category_id
    WHERE  rm.hotel_id = @hotel_id
```

- Re-test: snippet 5; the first call returns 202 with `Deluxe`. Test 16 still passes (it reads only `room_no` and counts).
- If asked for a new parameter instead (for example `@accessible_only BIT`): every caller must then pass it, since T-SQL functions need all arguments (or the keyword `DEFAULT`), so test 16 (`M1_tests.sql:358-361`) needs a sixth argument.

**Drill 6 (spare). "Require a 1-hour turnover gap between stays in the same room."**
- Lines 343-344 (`trg_Stay_NoOverlap`, rule 2): change to

```sql
      AND  i.scheduled_checkin < DATEADD(HOUR, 1, s.scheduled_checkout)
      AND  s.scheduled_checkin < DATEADD(HOUR, 1, i.scheduled_checkout);
```

- Same change in `trg_Reservation_NoOverlapOnReactivate`, lines 401-402 (`s1`/`s2`). Re-run the whole `M1_objects.sql` (`CREATE OR ALTER`).
- Re-test: `BEGIN TRAN;` then (new batch) call `usp_CreateReservation` for room 3 with check-in `'2027-02-16 12:30'`, check-out `'2027-02-18 12:00'` (1020 leaves at 12:00) -> rejected ("already booked"); with check-in `'2027-02-16 13:00'` or later -> accepted. Then `ROLLBACK`. Run `M1_tests.sql`: test 4 (14:00, a 2-hour gap) still passes.
