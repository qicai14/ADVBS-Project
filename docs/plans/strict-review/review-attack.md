# M1 attack review (constraints, triggers, usp_CreateReservation, fn_AvailableRooms)

Environment: throwaway container `advbs-attack` (SQL Server 2022, port 14338), repo `/Users/qicai/Projects/ADVBS/wt-specs`.
Loaded `sql/01_tables.sql`, `sql/02_data.sql`, `M1_objects.sql`; baseline `04_base_tests.sql` 18 PASS / 0 FAIL, `M1_tests.sql` 24 PASS / 0 FAIL.
All attacks ran inside `BEGIN TRAN ... ROLLBACK` (except the two-session concurrency test, whose rows were deleted). Attack scripts and raw output: `att.sql`, `att2.sql`, `att3.sql`, `cA.sql`/`cB.sql`, `*_out.txt` in this scratchpad folder.

## Bugs found

| # | Severity | Verdict | Finding |
|---|---|---|---|
| B1 | Medium | BUG | **fn_AvailableRooms and trg_Stay_NoOverlap disagree when times are not the standard 14:00/12:00.** The function compares DATEs (night-based); the trigger compares DATETIMEs. Existing stay ending 2027-06-05 **15:00** (late checkout): fn says room 101 is free for the night 06-05, but booking 06-05 14:00 is rejected by the trigger (A3). Existing stay starting 2027-06-05 **10:00** (early check-in): fn says free for night 06-04, booking 06-04 14:00 to 06-05 12:00 is rejected (A3b). So "available" rooms can fail to book. Fix: either compare datetimes in the fn (needs time params), or make the trigger night-based (CAST to DATE, as the fn does), and state one rule in the report. |
| B2 | Medium | WEAK | **Double booking under READ_COMMITTED_SNAPSHOT.** Two sessions booking overlapping dates on room 102: with default locking READ COMMITTED, B blocked until A committed, then was rejected (OK). With RCSI ON (the default on Azure SQL Database), both committed: stays 5278 (11-01..11-03) and 5279 (11-02..11-04) on the same room. The trigger's read of STAY sees the last committed version. Fix: add `WITH (READCOMMITTEDLOCK)` or `(UPDLOCK, HOLDLOCK)` to the STAY reads in trg_Stay_NoOverlap and trg_Reservation_NoOverlapOnReactivate, or mention the isolation assumption in the report. |
| B3 | Medium | WEAK | **60-night limit, category match and accessibility live only in the procedure.** Direct `INSERT STAY` of 400 nights accepted (A19); direct insert with room 301 (category 3) but `category_id = 1` accepted (A22); `UPDATE STAY SET accessible_requested = 1` on non-accessible room 101 accepted (A22). The brief says accessible rooms may only be assigned when available, and the report may claim these as enforced rules. Either move them into trg_Stay_NoOverlap (cheap: one more EXISTS each) or say clearly they are procedure-level only. |
| B4 | Medium | WEAK | **ROOM can be moved to another hotel or category under existing stays.** `UPDATE ROOM SET hotel_id = 2` on room 201 accepted, leaving 4 stays whose room is in a different hotel from the reservation (rule 1 of trg_Stay_NoOverlap bypassed); `UPDATE ROOM SET category_id = 4` leaves 4 category-mismatched stays (A26). No trigger on ROOM. Fix: trigger on ROOM (or say room hotel/category are immutable once used). |
| B5 | Low | WEAK | **Changing STAY dates does not touch STAY_NIGHT.** Extending stay 5023 to 9 nights leaves 3 STAY_NIGHT rows (A33); shrinking leaves orphan priced nights. Fine if changes must go through M4's change procedure, but nothing enforces that. |
| B6 | Low | WEAK | **usp_CreateReservation header comment is half wrong about caller transactions.** It says a failure inside a caller's transaction rolls the whole transaction back. True for failures in the write phase (A23: caller's GUEST insert lost, @@TRANCOUNT 0), but validation failures just `RETURN 1` and leave the caller's transaction open and intact (A23b: @@TRANCOUNT 1, caller's row survives). Behaviour is acceptable; the comment/report should say "write-phase failures".  |
| B7 | Low | WEAK (dependency) | **Maintenance clash not enforced by M1.** usp booked room 401 for 2027-02-05..07 inside planned maintenance (2027-02-01..20), rc = 0 (A28), because M5's `trg_Stay_BlockMaintenance` does not exist yet. fn_AvailableRooms correctly hides the room. Make sure M5 ships the trigger with the **same inclusive end-date rule** as the fn (fn treats expected/actual end day as still blocked, see A27). |
| B8 | Low | WEAK | **Past-dated bookings accepted.** usp created a reservation for 2025-01-01 (A21). A 2 h stay 23:00 to 01:00 counts as one night and is accepted (A21); defensible but worth a sentence. |
| B9 | Info | note | Scripts fail under the classic `sqlcmd` (ODBC, `/opt/mssql-tools18`) without `-I`: 01_tables.sql errors with Msg 1934 (QUOTED_IDENTIFIER) at line 222. go-sqlcmd (README's winget install) defaults ON, so the team is fine, but a marker using SSMS/old sqlcmd with QUOTED_IDENTIFIER OFF would fail. Consider `SET QUOTED_IDENTIFIER ON;` at the top of each script. |

No data-corruption bug was found in the core overlap rule: every multi-row, same-statement, swap, reactivation and hotel-move attack was handled correctly.

## All attacks

Format: attack -> expected / actual -> verdict (severity).

### Overlap trigger (trg_Stay_NoOverlap)
- **A1** multi-row INSERT of two overlapping stays, same room, one statement -> reject / rejected ("Room 101 ... already booked ... stay 5041") -> OK.
- **A2** multi-row INSERT, same-day turnover 12:00 out / 14:00 in -> accept / accepted -> OK.
- **A3** existing stay to 06-05 15:00, new check-in 06-05 14:00 -> trigger reject; fn should agree / trigger rejected but fn said room free -> BUG B1.
- **A3b** existing stay from 06-05 10:00, new stay 06-04 14:00 to 06-05 12:00 -> fn and trigger should agree / fn free, trigger rejected -> BUG B1.
- **A9** UPDATE room_id / check-in onto an occupied room -> reject / rejected (stay 5020) -> OK.
- **A10** UPDATE room_id to a Penang room on a KL reservation -> reject / rejected (rule 1) -> OK.
- **A11** UPDATE STAY.reservation_id to a Penang reservation, room kept -> reject / rejected -> OK.
- **A11b** same with an unassigned stay -> accept, hotel_id becomes 2 / accepted, hotel_id = 2 -> OK.
- **A14** multi-row UPDATE swapping rooms of two same-dates stays -> accept (final state valid) / accepted -> OK.
- **A15** shift both back-to-back stays in room 201 by +1 day in one UPDATE -> accept / accepted -> OK. **A15b** shift only the first -> reject / rejected -> OK.
- **A30** one INSERT: two back-to-back active stays + one overlapping stay of a Cancelled reservation -> accept / accepted -> OK.
- **A32** INSERT...SELECT 200 back-to-back stays (one statement) -> accept / accepted; then late checkout +3 h on one -> reject / rejected -> OK.

### Constraints
- **A16** CK_STAY_dates: checkout = checkin, and checkout < checkin via UPDATE -> reject / both rejected -> OK.
- **A17** NULL scheduled_checkin -> reject / rejected (NOT NULL) -> OK.
- **A18** CK_STAY_checkin_room: set actual_checkin on a NULL-room stay; un-assign room of in-house stay 5010 -> reject / both rejected -> OK.

### Reactivation (trg_Reservation_NoOverlapOnReactivate)
- **A6** cancelled 1011 (room 201, 2026-02-14..16), room rebooked 02-15..17, delete CANCELLATION, set Confirmed -> reject / rejected -> OK.
- **A6b** reactivate without deleting the CANCELLATION row -> reject / rejected by FK_CANCELLATION_RESERVATION -> OK.
- **A7** two Cancelled reservations with overlapping stays reactivated in one UPDATE -> reject / rejected -> OK.
- **A7b** one Cancelled reservation holding two overlapping stays in the same room, reactivated -> reject / rejected -> OK.
- **A8** NoShow -> Checked In with no clash -> accept / accepted -> OK.
- **A24** one batch: book, cancel (+CANCELLATION), rebook same dates for another guest, reactivate first -> reject / rejected -> OK.
- **A24b** while Cancelled, move the stay onto an occupied room/date (accepted, correct: inactive), then reactivate -> reject / rejected -> OK.
- **A31** status Cancelled->Confirmed and hotel_id 1->2 in one UPDATE -> reject / rejected (rule 1 via sync trigger) -> OK.

### hotel_id sync (trg_Stay_SyncHotel, trg_Reservation_SyncStayHotel)
- **A12** move reservation 1021 (room-assigned stay) to hotel 2 -> reject / rejected -> OK.
- **A12b** same after un-assigning rooms -> accept, both stays hotel_id 2 / 2 of 2 -> OK.
- **A13** UPDATE STAY.hotel_id to wrong value, INSERT with wrong hotel_id, UPDATE to NULL -> corrected / 0 mismatched rows left -> OK.
- **A13c** wrong hotel_id on 5020 -> silently corrected / accepted -> OK.

### usp_CreateReservation
- **A4** same room twice, overlapping, in one TVP -> reject, nothing saved / rejected via trigger, rolled back -> OK.
- **A5** same room back-to-back + one by category -> accept, 8 nights, hotel_id filled / rc 0, 8 nights, 3 of 3 -> OK.
- **A19** exactly 60 nights -> accept / rc 0, 60 nights. 61 nights -> reject / rejected. 400 nights by direct INSERT -> ideally reject / accepted -> WEAK B3.
- **A19b** 60 nights crossing into 2028 (no rate) -> reject / rejected ("No room rate") -> OK.
- **A19c** across rate boundary 06-30/07-01 -> accept, 3 nights / rc 0, 3 nights -> OK.
- **A20** category mismatch, other-hotel room, no room and no category, unknown category 999, non-accessible room for accessible request, 0 nights, reversed dates, NULL hotel, category with no room at hotel 2 -> all reject / all rejected with clear messages; no orphan reservations -> OK. (cat 999 and "cat 4 at hotel 2" are rejected by the rate check, so the message is about rates rather than the category; Low.)
- **A21** past-dated 2025 booking -> arguably reject / accepted -> WEAK B8. 23:00 to 01:00 -> accepted as 1 night (note).
- **A22** direct INSERT category mismatch; accessible request on non-accessible room via UPDATE -> reject / accepted -> WEAK B3.
- **A23** proc fails in trigger inside caller transaction -> documented: whole txn rolled back / @@TRANCOUNT 0, caller's row gone -> OK as documented. **A23b** proc fails validation inside caller txn -> per comment, rolled back / caller txn still open, row kept -> WEAK B6 (comment). **A23c** no TRY in caller -> Msg 50000 shown, rc 1, @reservation_id NULL, batch continues -> OK.
- **A28** room under planned maintenance -> reject / rc 0 (M5 trigger missing) -> WEAK B7.

### fn_AvailableRooms (A27, as_of 2026-10-19 unless stated)
- Room 202, open job 10-10, expected end 10-30: night 10-09 (checkout = start) free=1 OK; night 10-30 free=0 (end inclusive) OK; night 10-31 free=1 OK; 2027-05 with as_of 10-31 (overdue) free=0 OK; as_of 10-30 free=1 OK; as_of NULL free=1 (NULL treated as "not overdue"; Low, document or default to today).
- Room 401 planned 02-01..02-20: night 02-20 free=0, night 01-31 free=1 -> OK (inclusive end).
- Room 9 Penang, actual end 01-18 (overran): nights 01-16 and 01-18 free=0 -> OK.
- Reversed dates, NULL hotel -> 0 rows -> OK.
- Room 201 turnover day 02-14 (5021 checks in) free=0; 02-13 free=0 -> OK.
- **A29** stay with early actual_checkout still blocks the room for remaining scheduled nights -> design choice (scheduled dates rule); OK, mention if asked.

### FK actions on delete (A25)
- DELETE RESERVATION 1003 (checked out, billed) -> reject / rejected by FK_BILL_RESERVATION -> OK (history protected).
- DELETE RESERVATION 1021 (pending, no bill) -> cascade / stays 0, 6 STAY_NIGHT rows removed -> OK.
- DELETE ROOM with stays -> reject (FK_STAY_ROOM) -> OK. DELETE STAY 5010 with services -> reject (FK_RESERVATION_SERVICE_STAY) -> OK. DELETE RATE_PLAN in use -> reject (FK_RESERVATION_RATE_PLAN) -> OK.
- DELETE all ROOM_RATE rows of plan 1 -> accepted; booked nights keep their snapshot price -> OK (by design).

### Room master data (A26)
- Move room 201 to hotel 2 / change its category while it has stays -> ideally reject / accepted, 4 stays left inconsistent -> WEAK B4.

### Concurrency (two sessions, A holds its transaction 6 s)
- Locking READ COMMITTED (default): B blocks ~4 s, then rejected -> OK.
- READ_COMMITTED_SNAPSHOT ON: both bookings commit, room double-booked -> WEAK B2.
