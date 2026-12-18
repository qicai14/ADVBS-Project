# Strict viva review: M1 (Lim Qi Cai), Reservations and Availability

Examiner stance: "a trigger that works but can't be explained gets zero", and the examiner may ask for live code changes.
Files reviewed (wt-specs): `M1_Reservations_Availability/M1_objects.sql`, `M1_tests.sql`, `M1_queries.sql`, `M1_optimisation.sql`, `M1_viva.md`, `design/erd.md`, `docs/lecture-tips.md`, `sql/01_tables.sql` (indexes, ROOM_RATE trigger), lectures W5, W6, W9, W10.
Legend. Covered: yes / partly / no / wrong (meaning `M1_viva.md` gives an incorrect or misleading answer). Severity: H = likely to lose marks if he fumbles it; M = a follow-up that separates A from B; L = polish.

---

## A. Triggers (W6)

**Q1. Slide 26 (LowCredit) does RAISERROR *then* ROLLBACK. You do the reverse. Justify it, and say what happens to statements after ROLLBACK inside a trigger.**
Covered: partly (viva Q3 gives the TRY/CATCH reason but never mentions the slide or what runs afterwards).
Answer: inside a caller's TRY block, a severity-16 RAISERROR in the trigger moves control to the caller's CATCH, so a ROLLBACK placed after it would never run (`M1_objects.sql:295-297`, `:323-329`; test 14, `M1_tests.sql:310-328`). After ROLLBACK the trigger *keeps running*: the RAISERROR and RETURN still execute. Any data change made after the ROLLBACK, still inside the trigger, is **not** rolled back. When the trigger ends, the batch is aborted (Msg 3609). Say "I reversed the slide's order on purpose" before he asks.
Severity: H

**Q2. Why AFTER and not INSTEAD OF? Your viva says "only one INSTEAD OF trigger per action, and M4/M5 also have triggers on STAY". Is that a real reason?**
Covered: partly, and the main argument is weak. The one-per-action limit (W6 slide 31) only stops a *second INSTEAD OF* trigger. AFTER triggers by M4/M5 could sit alongside a single INSTEAD OF. If the examiner knows this, the argument falls apart.
Better answer: (1) an INSTEAD OF trigger cancels the statement, so it would have to re-issue the INSERT/UPDATE itself, column by column, and break again whenever STAY changes. (2) An INSTEAD OF trigger sees the new rows only in `inserted`, not in STAY, so two new rows that clash with *each other* need a second check. An AFTER trigger gets this for free, because both rows are already in STAY (`:290-294`; test 9, `M1_tests.sql:176-194`). (3) Rejections are the rare case, and the cost the slide names ("data changed twice", W6 slide 15) only applies when a row is rejected. Keep the one-per-action point as a minor extra only.
Severity: H

**Q3. Is the trigger multi-row safe? Show me what would break if it weren't.**
Covered: yes (viva Q6). Make it concrete: the trigger joins the whole `inserted` set (`:332-344`), and `TOP (1)` only picks *one* clash for the message. The single-row anti-pattern is `SELECT @room = room_id FROM inserted`, which reads one arbitrary row and lets the others through. Test 8 (`M1_tests.sql:155-174`) shows one bad row rejects the whole statement.
Severity: M

**Q4. Why `IF NOT EXISTS (SELECT 1 FROM inserted) RETURN` and not `IF @@ROWCOUNT = 0 RETURN`?**
Covered: no.
Answer: an AFTER trigger fires once per *statement*, even when zero rows are affected (for example `UPDATE STAY ... WHERE 1=0`). `@@ROWCOUNT` would have to be the very first statement: `SET NOCOUNT ON` and other SET statements reset it to 0. It also counts all MERGE actions together. Checking `inserted` (`:88`, `:306`) works regardless of statement order. If he insists on `@@ROWCOUNT`, put it *before* `SET NOCOUNT ON` (live drill L2).
Severity: H (the brief explicitly lists @@ROWCOUNT / multi-row as a viva topic)

**Q5. What does `UPDATE(room_id)` actually test? Is it "did the value change"?**
Covered: no (viva mentions the guard only in passing).
Answer: no. `UPDATE(col)` is TRUE when the column appears in the SET list, even if the new value equals the old one. On INSERT it is TRUE for every column. So the guard at `:307-309` only skips the check for statements that never mention room/dates/reservation/hotel (for example, a check-in setting `actual_checkin`). To test real change, compare `inserted` with `deleted`.
Severity: M

**Q6. `trg_Stay_SyncHotel` updates STAY from inside a STAY trigger. Does it fire itself? Which triggers fire, and how many times, for one INSERT?**
Covered: partly (the spare note at viva line 147 mentions the IF UPDATE guard only).
Answer: it does not fire itself, because `RECURSIVE_TRIGGERS` is OFF by default. Its UPDATE (`:90-95`) is a *nested* statement, so the other AFTER UPDATE triggers on STAY fire for it (nested triggers are ON by default, max 32 levels). `trg_Stay_NoOverlap` sees `UPDATE(hotel_id)` = TRUE and runs once for that nested UPDATE, then again for the original INSERT. So one insert is checked twice: correct, but double the work. `sp_settriggerorder 'First'` (`:100-101`) makes sure the copy is filled before the other STAY triggers run. A rollback in the nested trigger undoes the whole outer statement.
Severity: H

**Q7. Why a second trigger on RESERVATION (re-activation)? Give the exact gap.**
Covered: yes (viva Q7; `:357-412`; test 13). Add: it checks only Cancelled/NoShow to active (`:398-399`), using `deleted` for the old status. That is the textbook use of the before image (W6 slide on UPDATE: `deleted` holds the before image).
Severity: M

**Q8. Msg 3609 appears in your demo. Is that an error in your code?**
Covered: yes (viva line 23, Q3). It is how SQL Server reports that a trigger ended the transaction. The batch is aborted, which is why the snippets need `GO` (`M1_viva.md:42`).
Severity: L

## B. Stored procedure and transactions (W5, W9)

**Q9. In snippet 4, the viva says "CATCH rolls back". Does it?**
Covered: wrong (`M1_viva.md:25`, "CATCH rolls back, nothing saved").
Answer: by the time CATCH runs, `trg_Stay_NoOverlap` has *already* rolled back (`:348`), so `@@TRANCOUNT` is 0 and the guarded `IF @@TRANCOUNT > 0 ROLLBACK` at `:276` does nothing. CATCH's rollback only acts on failures that do not come from a trigger (the count safety net at `:266-270`, an FK error, or a PK error on STAY_NIGHT). Say "the trigger rolled back; CATCH found nothing open and just reported the error". The guard is there precisely so that CATCH does not raise Msg 3903.
Severity: H (a strict examiner will catch this, because it shows he understands the code rather than having memorised it)

**Q10. What happens if a caller already has a transaction open and calls `usp_CreateReservation`, and it fails?**
Covered: no (only the code comment at `:132-134`).
Answer: BEGIN TRAN takes `@@TRANCOUNT` from 1 to 2. A ROLLBACK (by the procedure or the trigger) rolls *everything* back to 0, including the caller's earlier work, and the caller gets Msg 266 (transaction count mismatch after EXECUTE). This is a deliberate choice: the caller's unit of work is not valid if the booking fails. The alternative is `SAVE TRANSACTION` plus `ROLLBACK TRANSACTION savepoint` when `@@TRANCOUNT > 0` on entry. Note that this cannot protect against the *trigger's* full rollback anyway.
Severity: M

**Q11. Why SCOPE_IDENTITY() and not @@IDENTITY?**
Covered: no.
Answer: `:239`. `@@IDENTITY` returns the last identity value from *any* scope, including identities inserted by a trigger on RESERVATION (for example an audit row by another member). `SCOPE_IDENTITY()` returns only the value from this procedure's own INSERT.
Severity: M

**Q12. You validate before BEGIN TRAN. Isn't that a race (check then act)?**
Covered: partly (viva Q9 covers the count check, not the race in general).
Answer: yes, the pre-checks (`:171-231`) are only there to fail fast with a clear message and are not trusted. The real guarantees run inside the transaction: the overlap trigger, the FKs, and the count safety net for rates (`:263-270`). Rate overlaps are blocked by the shared `trg_RoomRate_NoOverlap` (`sql/01_tables.sql:461-480`), so pricing cannot find two rates for one night.
Severity: M

**Q13. Two receptionists book room 201 for the same nights at the same moment. Walk through the locking (W9).**
Covered: partly (the viva spare at line 151 says "second waits, then is rejected", but leaves out the deadlock case and RCSI).
Answer: each session INSERTs its STAY row first and holds an X lock on it until commit (2PL, W9). Then its AFTER trigger reads STAY through `IX_STAY_room_dates` (`sql/01_tables.sql:397`). Under locking READ COMMITTED, a reader that reaches the other session's uncommitted row must wait. If both have inserted before either reads, each waits for the other. That is a **deadlock**: SQL Server picks a victim (Msg 1205) and rolls it back, and the other commits. Either way there is no double booking; the worst case is a retry. Caveat: with READ_COMMITTED_SNAPSHOT ON (Azure default, not on the Docker build), readers see the last committed version. Both triggers could then pass, which *would* allow a double booking. The fix would be `WITH (UPDLOCK, HOLDLOCK)` on the trigger's STAY read, or SERIALIZABLE. This maps to W9's lost update / uncommitted dependency examples.
Severity: H

**Q14. Why does the procedure RAISERROR then `RETURN 1` in every validation branch? Wouldn't RAISERROR stop it?**
Covered: no.
Answer: outside a TRY block, a severity-16 RAISERROR does *not* end the procedure. Without `RETURN` it would carry on and insert. The return code follows the W5 slide 14 pattern (`RETURN 0` = success, non-zero = failure; caller uses `EXEC @rc = ...`). In the CATCH block, re-raising with RAISERROR (`:278-279`) loses the original error number (it becomes 50000). THROW would keep it.
Severity: M

**Q15. A same-day 14:00 to 18:00 stay: the CHECK allows it, the procedure rejects it. Isn't the rule inconsistent?**
Covered: no.
Answer: `CK_STAY_dates` compares datetimes (`:28-29`), so 14:00 to 18:00 passes. The procedure requires a later *date* (`:185-186`) because a zero-night stay has no STAY_NIGHT to price. A direct INSERT can create a zero-night stay that bills nothing. Honest answer: a known gap. Fix: `CHECK (CAST(scheduled_checkout AS DATE) > CAST(scheduled_checkin AS DATE))`, which works like drill 3.
Severity: M

**Q16. Your night generator is `(VALUES 0..7) CROSS JOIN (VALUES 0..7)`. How many nights can it produce, and how does that relate to the 60-night cap?**
Covered: no. This is the biggest live-modify trap.
Answer: 8 x 8 = 64 rows, and `TOP (DATEDIFF(...))` takes the first N (`:221-225`, `:252-256`). The 60-night cap (`:188-190`) keeps every stay under 64. A 70-night stay would quietly produce only 64 nights: the pre-check would miss nights 65-70, and the INSERT would price only 64. The count safety net (`:266-270`) would then raise "could not be priced", which is misleading. See L1.
Severity: H

**Q17. Why a table-valued parameter? Why `READONLY`? Why a procedure, not a function?**
Covered: partly (viva Q8). Add: a TVP *must* be READONLY in T-SQL. It allows a multi-room booking in one call and one transaction (atomicity, W9 ACID). Functions cannot change tables (INSERT/UPDATE) and cannot have OUTPUT parameters (W5 slide notes).
Severity: L

## C. Function and availability semantics

**Q18. Can `fn_AvailableRooms` say a room is free that the trigger then rejects?**
Covered: no.
Answer: yes, at the edges. The function compares on `CAST(... AS DATE)` (`:463-464`), but the trigger compares full datetimes (`:343-344`). Example: stay A leaves 14 Feb 12:00. Asking the function for a 14 Feb check-in says free, which is correct. But a booking with check-in 14 Feb **10:00** (early check-in) is rejected by the trigger. That is a business choice (the function works in nights, the trigger in clock times) and the trigger is the authority. Know this before he finds it.
Severity: M

**Q19. Maintenance end is compared with `>=` but stays with `>`. Why the asymmetry?**
Covered: no.
Answer: a maintenance end date is *inclusive* (the room is out on that day: `M1_queries.sql:13-16`). A check-out date is *exclusive* (the guest is gone, and the night belongs to the next guest). So `end >= @checkin_date` (`:471`) versus `checkout > @checkin_date` (`:464`).
Severity: M

**Q20. `@category_id IS NULL OR rm.category_id = @category_id`: any performance issue?**
Covered: no.
Answer: this "catch-all" predicate can stop the optimiser from seeking on category, because one cached plan must serve both cases. It is fine at this data size, and because the function is inline it is expanded into the caller (`:433-437`). Fixes: `OPTION (RECOMPILE)` at the caller, or two separate branches.
Severity: L

## D. Optimisation and indexes (W10)

**Q21. Classify your strategy on the W10 menu and state all the slide-20 disadvantages that apply.**
Covered: partly (viva Q13 gives "redundancy and an extra write").
Answer: "Duplicating FK attributes in 1:* to reduce joins" (W10 slides 15-16): hotel_id is RESERVATION's FK, copied down to STAY to give a direct STAY to HOTEL link, like branchNo in PrivateOwner on the slide. Slide 20 disadvantages: (a) slows updates, since there is a sync UPDATE on every STAY insert or move plus nested trigger firing (Q6); (b) increases relation size, which is measured: STAY logical reads rose from 15 to 27 (viva Q14); (c) more complex implementation (two triggers, trigger order); (d) application-specific, and must be re-checked if the queries change; (e) less flexible. Say all five.
Severity: H

**Q22. Why keep it in sync with triggers instead of declaratively?**
Covered: no.
Answer: an alternative is a composite FK `(reservation_id, hotel_id)` referencing a UNIQUE `(reservation_id, hotel_id)` on RESERVATION, with `ON UPDATE CASCADE` and `hotel_id NOT NULL`. That is the same pattern the schema already uses for the subtypes (`UQ_RESERVATION_id_status`, `sql/01_tables.sql:142`). It is declarative, needs no trigger, and can never be NULL. Trade-offs: every INSERT must then supply hotel_id (the procedure could), it needs an extra unique index on RESERVATION, and it adds a cascade path. Why triggers were chosen: callers never need to know the column exists (other members' DML stays unchanged), and it matches W6. The weak spot to admit: the column is nullable (`:56-57`), so if a trigger is disabled the copy goes NULL silently. Test 12a and check O1c detect this.
Severity: H

**Q23. Is `CAST(s.scheduled_checkin AS DATE) <= @to_date` sargable? You avoided `YEAR()` in query vii for that reason.**
Covered: no.
Answer: CAST of a datetime/datetime2 to DATE is a special case the optimiser *can* still seek on (it rewrites it as a dynamic range). `YEAR(col)` cannot be used for a seek, which is why vii uses a range (`M1_queries.sql:233-234`). Either way, query iv's gain comes from removing the join, not from an index on dates.
Severity: M

**Q24. Which index supports your overlap trigger? Why no index on STAY.hotel_id?**
Covered: no.
Answer: `IX_STAY_room_dates (room_id, scheduled_checkin) INCLUDE (scheduled_checkout, reservation_id)` (`sql/01_tables.sql:397`). The trigger's `s.room_id = i.room_id` becomes a seek, and the INCLUDE columns cover the date and reservation reads without key lookups. No hotel_id index: indexing is a separate strategy (Lab 10). Each member must use a distinct strategy (`docs/lecture-tips.md:64`), and adding one would blur what the measurement attributes to the denormalisation (`sql/01_tables.sql:390-394`).
Severity: M

**Q25. Your measured gain is mostly ROOM_CATEGORY reads, 1,690 to 4. Isn't that a plan change rather than your denormalisation?**
Covered: yes (viva Q14). It is defensible: removing the join lets the optimiser aggregate STAY by category before the lookup. Also say: logical reads do not depend on caching (unlike elapsed time), and check O1a proves the answer is unchanged.
Severity: M

## E. Queries

**Q26. ROLLUP(h.name, rc.category_name): which grouping sets does it produce? Write the GROUPING SETS equivalent. Why does a hotel's subtotal not equal the sum of its rows?**
Covered: partly (viva Q15 covers ROLLUP vs CUBE and COUNT DISTINCT).
Answer: `GROUPING SETS ((h.name, rc.category_name), (h.name), ())`. CUBE would add `(rc.category_name)`. COUNT(DISTINCT) is not additive: a reservation with Deluxe and Family stays counts once in each category but once in the subtotal (`M1_queries.sql:149-150`). GROUPING() returns 1 on super-aggregate rows, which tells a real NULL apart from a subtotal row (`:152-155`). Trap: grouping by `h.name` rather than `hotel_id` would merge two hotels with the same name. The names are unique in the seed data, but say so.
Severity: H (the lecturer said twice he will ask about ROLLUP/CUBE: `lecture-tips.md:45`, `:57`)

**Q27. Query vi: why NOT EXISTS and not NOT IN or LEFT JOIN ... IS NULL?**
Covered: no.
Answer: `NOT IN (subquery)` returns no rows at all if the subquery yields a NULL. NOT EXISTS has no such trap and stops at the first match. LEFT JOIN with IS NULL gives the same result, but duplicates must be thought about. Also: "confirmed" means `status = 'Confirmed'` only (`M1_queries.sql:9`), so a Checked In reservation does not count. Be ready to defend that reading of the brief.
Severity: M

**Q28. Query vii: why MAXRECURSION 400? What happens in a leap year?**
Covered: yes (viva spare). 2028 has 366 days, so 365 recursions, still under 400 (`M1_queries.sql:209-213`, `:247`). Without the hint, the default limit of 100 aborts the query with Msg 530.
Severity: L

## F. Design

**Q29. CK_STAY_checkin_room: why a CHECK and not NOT NULL on room_id?**
Covered: partly (viva spare). A stay may legitimately wait without a room while it is only a booking (category-only request, the chasm-trap note in `design/erd.md:394`). It may not be checked in without one (`M1_objects.sql:33-47`). NOT NULL would forbid unassigned bookings, the rooms-later flow that snippet 3, row 3, relies on.
Severity: M

**Q30. A no-show releases the room. Who decided that, and how many places would change if the business reversed it?**
Covered: partly (viva Q5 cites D6). See L5: the rule is repeated in five places, which is the price of not putting "active stay" in one view or function.
Severity: M

---

## G. Six live-modify requests not already drilled in `M1_viva.md`

**L1. "Allow stays of up to 90 nights."**
Covered: no. Drill 4 only *lowers* the cap, which is safe.
Change `:189-190` to `> 90`. **And** enlarge the tally in both generators (`:221-225` and `:252-256`), for example add `CROSS JOIN (VALUES (0),(1)) c (n)` and `ORDER BY a.n, b.n, c.n` (128 rows). Otherwise a 70-night booking fails with the misleading "could not be priced" message from the safety net. Re-test with a 70-night booking (note: needs rates for every night).
Severity: H

**L2. "Use @@ROWCOUNT for the early exit in trg_Stay_NoOverlap."**
Covered: no.
Replace `:305-306` with `IF @@ROWCOUNT = 0 RETURN;` placed **before** `SET NOCOUNT ON;`. Explain why the order matters (Q4). Re-test: `UPDATE STAY SET room_id = room_id WHERE 1 = 0;` returns at once.
Severity: H

**L3. "Log every rejected overlap attempt to an audit table."**
Covered: no.
Trap: an INSERT into the log *before* `ROLLBACK TRANSACTION` is undone along with everything else. Put it **after** the ROLLBACK (`:348`) and before the RAISERROR. Statements after a ROLLBACK inside a trigger run outside the rolled-back transaction, so the log row survives. Sketch: `INSERT INTO OVERLAP_LOG (room_id, other_stay, attempted_at) VALUES (..., @other_stay, SYSDATETIME());`. Create the table first, outside the trigger.
Severity: H

**L4. "Return the booking's total price from the procedure as well."**
Covered: no.
Add `@total_price DECIMAL(12,2) = NULL OUTPUT` as the *last* parameter (the default keeps existing callers and tests working). After the STAY_NIGHT insert (`:261`): `SELECT @total_price = SUM(sn.rate_charged) FROM STAY_NIGHT sn JOIN STAY s ON s.stay_id = sn.stay_id WHERE s.reservation_id = @reservation_id;`. Set it to NULL in CATCH. Re-test with snippet 3: expect 3102.00.
Severity: M

**L5. "No-shows should keep the room blocked."**
Covered: no.
Remove `N'NoShow'` from the active-stay filter in: `trg_Stay_NoOverlap` `:341-342`, `trg_Reservation_NoOverlapOnReactivate` `:398-400` (the `d.status` list and both active filters), `fn_AvailableRooms` `:462`, query i `M1_queries.sql:51`, and query vii `:232` (if no-show nights now count as sold). Test 15 will then FAIL, which is expected; say so. Point out that this repetition argues for one shared definition of "active stay".
Severity: M

**L6. "Rewrite trg_Stay_NoOverlap as INSTEAD OF INSERT."**
Covered: no.
Outline: `INSTEAD OF INSERT`. Check (a) `inserted` against STAY and (b) `inserted` against itself, using a self-join on `i1.room_id = i2.room_id` and a row-number tie-break, since identity values do not exist yet. Then `INSERT INTO STAY (...) SELECT ... FROM inserted`. RAISERROR without ROLLBACK, because nothing was written yet. Consequences: only one INSTEAD OF INSERT is allowed on STAY. The re-issued INSERT still fires the AFTER triggers (SyncHotel, M4/M5). UPDATE needs its own AFTER UPDATE trigger, or a second INSTEAD OF UPDATE. Even if he does not make you write it, explaining this outline answers Q2 convincingly.
Severity: M

---

## Top 10 gaps to rehearse

1. **Q9 (wrong in viva):** in snippet 4 the *trigger* rolls back. CATCH finds `@@TRANCOUNT = 0` and only reports. Fix `M1_viva.md:25` wording.
2. **Q2:** replace the weak "one INSTEAD OF per action" argument with: AFTER sees new rows in the table (self-clash check), no re-issued DML, and the slide-15 cost only applies on rejection.
3. **Q16 / L1:** the 8x8 = 64-row night generator is why the cap is 60. Raising the cap needs a bigger tally in two places.
4. **Q4 / L2:** `@@ROWCOUNT` versus checking `inserted`. Zero-row statements still fire triggers, and SET NOCOUNT resets `@@ROWCOUNT`.
5. **Q1 / L3:** ROLLBACK before RAISERROR versus slide 26. Statements after ROLLBACK inside a trigger still run and are not undone (audit-log trick).
6. **Q6:** nested firing. SyncHotel's UPDATE re-fires NoOverlap (`UPDATE(hotel_id)` TRUE), so each insert is checked twice. Recursive triggers are OFF; trigger order is 'First'.
7. **Q13:** concurrency. X lock plus a blocked reader under locking READ COMMITTED, or a deadlock victim (1205). Under RCSI it would double-book; fix with UPDLOCK/HOLDLOCK or SERIALIZABLE.
8. **Q21 / Q22:** all five W10 slide-20 disadvantages, plus the composite-FK `ON UPDATE CASCADE` alternative and the nullable-copy weakness.
9. **Q26:** ROLLUP as GROUPING SETS, CUBE's extra set, COUNT(DISTINCT) not additive, the role of GROUPING().
10. **Q10 / Q11 / Q14:** the procedure inside an outer transaction (Msg 266, savepoints), SCOPE_IDENTITY versus @@IDENTITY, why RETURN follows every RAISERROR.
