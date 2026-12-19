# M4 spec: Changes, cancellations and no-shows

Owner slot: **M4 Melvin**. Folder: `M4_Changes_Cancellations_NoShows/`. Drafted 18 Dec 2026 for Lim to review; posted as an issue from `M4-issue.md` (D10).
Read first: `AGENTS.md`, `GLOSSARY.md` (cancellation, no-show, active stay), `design/erd.md` section 2 (the EER outcome subtypes), `docs/sql-conventions.md`, the `member-slot` skill, and `M1_Reservations_Availability/` as the worked example.

Dates: first commit by **29 Dec** (D2 fallback cut-off). Slot done by **2 Jan** (D1: hand-in 10 Jan; demo-ready by 3 Jan because presentations may start the week of 4 Jan).
Your 7 queries are part of the group's **28** (4 members x 7; M3 dropped).

## 1. Scope from the brief

> "A reservation may be Pending, Confirmed, Checked In, Checked Out, or Cancelled. ... Guests may change their stay dates or room category, subject to availability and any price difference. A cancellation made less than 48 hours before the scheduled check-in time incurs a charge equal to the first night's room rate. A guest who does not arrive by the hotel's check-in deadline is recorded as a no-show and charged according to the reservation's rate plan."

Tables: `RESERVATION` (status = subtype discriminator), `CANCELLATION` and `NO_SHOW` (EER disjoint subtypes, D6), `STAY`, `STAY_NIGHT`, `RESERVATION_CHANGE`, `ROOM_RATE`, `RATE_PLAN`, `HOTEL`.

Rules already in the base that you build on:
- Subtype order of writes: set `RESERVATION.status` first, then insert the `CANCELLATION` / `NO_SHOW` row; the subtype FK `(reservation_id, status)` rejects the row otherwise (`docs/sql-conventions.md`).
- A no-show is status `NoShow` plus a `NO_SHOW` row; it is never a cancellation (D6).
- Room availability on a date change is already enforced by M1's `trg_Stay_NoOverlap` (and M5's maintenance trigger); you do not re-check it.
- `trg_Stay_SyncHotel` (M1) also updates STAY, so your AFTER UPDATE trigger must act only when its own columns changed (`IF UPDATE(...)`, AGENTS.md gotcha).

## 2. Objects

All in `M4_objects.sql`, rerunnable, each with a header comment: owner slot, business rule (quote the brief), inputs, tables, errors.

### 2.1 Constraints (two; the lecturer gives more marks for more than one, 29 Oct 0:02)
- **`CK_RESERVATION_status`**: `CHECK (status IN (N'Pending', N'Confirmed', N'Checked In', N'Checked Out', N'Cancelled', N'NoShow'))` on `RESERVATION`. The base schema leaves this list to you (`01_tables.sql` comment). `NoShow` is added to the brief's five values because of D6.
- **`CK_RESERVATION_CHANGE_real`**: a logged change must be a real, valid change ("guests may change their stay dates or room category"): `CHECK (new_checkout > new_checkin AND (old_checkin <> new_checkin OR old_checkout <> new_checkout OR old_category_id <> new_category_id))` on `RESERVATION_CHANGE`. The four seed changes pass (checked 18 Dec).
- For each: `DROP CONSTRAINT IF EXISTS`, then `ALTER TABLE ... WITH CHECK ADD CONSTRAINT`.
- Viva angle: the status is also the EER discriminator; without this list a typo such as `Canceled` would silently make a reservation "active" again. The second one guards the audit table your trigger writes, so a bug in the trigger cannot log a no-op change.

### 2.2 Function (D12): `dbo.fn_CancellationCharge(@reservation_id INT, @cancelled_at DATETIME2(0)) RETURNS DECIMAL(10,2)`
- First check-in = `MIN(STAY.scheduled_checkin)` of the reservation.
- Late = `@cancelled_at > DATEADD(HOUR, -48, first_checkin)` (strictly less than 48 hours before; exactly 48 h is free, seed 1013).
- Late charge = the first night's `STAY_NIGHT.rate_charged` (the rate agreed at booking, not today's rate). Seed data takes the earliest night of the reservation (`ORDER BY night_date, stay_id`); for a multi-room booking you may instead sum each room's first night. Pick one, say which in the report and viva (open point for Lim, section 7).
- Else 0.00.
- Used by `usp_CancelReservation` and usable in query xxviii to check stored charges. Why a function: one value, callable inside a SELECT; the rule lives in one place.

### 2.3 Stored procedure (W5): `usp_CancelReservation`
- `@reservation_id INT, @cancelled_at DATETIME2(0) = NULL` (NULL = `SYSDATETIME()`; tests pass a fixed time), `@charge DECIMAL(10,2) OUTPUT`; returns 0.
- Checks (`RAISERROR(..., 16, 1)` + `RETURN`, message contains **`cannot be cancelled`** for the status and time cases):
  - reservation exists;
  - status is `Pending` or `Confirmed` (a checked-in, checked-out, cancelled or no-show reservation cannot be cancelled);
  - `@cancelled_at` is before the first scheduled check-in (after that the guest is a no-show, not a cancellation).
- In one transaction: `@charge = dbo.fn_CancellationCharge(...)`; `UPDATE RESERVATION SET status = N'Cancelled'`; `INSERT INTO CANCELLATION (reservation_id, cancelled_at, charge_amount)`.
- Effect worth showing: the cancelled stays stop being active, so M1's `fn_AvailableRooms` lists the room again.

### 2.3b Stored procedure, required: `usp_RecordNoShow`
- A guest who does not arrive by the hotel's check-in deadline is recorded as a no-show (brief). Without this procedure nothing writes the NoShow status and the `NO_SHOW` row (D6).
- `@reservation_id INT, @recorded_at DATETIME2(0) = NULL` (NULL = `SYSDATETIME()`; tests pass a fixed time), `@charge DECIMAL(10,2) OUTPUT`; returns 0.
- Checks (`RAISERROR(..., 16, 1)` + `RETURN`): reservation exists; status is `Pending` or `Confirmed`, else message contains **`cannot be a no-show`**; `@recorded_at` is after `HOTEL.checkin_deadline` on the date of the first scheduled check-in (the deadline is a `TIME`; compare with the check-in date plus that time), else message contains **`deadline`**.
- In one transaction: `@charge` = `ROUND(rate_plan.noshow_charge_pct / 100 * SUM(STAY_NIGHT.rate_charged), 2)` over the reservation's stays (same SQL shape as the `NO_SHOW` insert in `02_data.sql`); `UPDATE RESERVATION SET status = N'NoShow'` first, then `INSERT INTO NO_SHOW (reservation_id, recorded_at, charge_amount)`.
- Effect worth showing: the stays stop being active, so M1's `fn_AvailableRooms` lists the room again.

### 2.4 Trigger (W6): `trg_Stay_LogChange` (AFTER UPDATE on `STAY`)
- Fires on work only when `UPDATE(scheduled_checkin) OR UPDATE(scheduled_checkout) OR UPDATE(category_id)`, and only for rows whose values really differ between `deleted` and `inserted`.
- Rejects (rollback, then error):
  - the reservation is not `Pending` or `Confirmed`: message contains **`cannot be changed`** (a finished, cancelled or no-show stay is history);
  - a new night has no `ROOM_RATE` for the hotel, new category and rate plan: message contains **`no rate`**;
  - **Proposed (Lim to confirm):** the stay already has an assigned `room_id` and the new `category_id` differs from that room's category: message contains **`room category`**. A category change on an assigned room is only valid if the same statement also clears or changes `room_id` (set `room_id = NULL` to release the room, to be assigned again by M1's rules); otherwise the stay would sit in a room of the old category. The trigger checks the `inserted` row, so one UPDATE can change both.
- Otherwise, for each changed stay (set-based, multi-row safe):
  1. old price = `SUM(rate_charged)` of its current `STAY_NIGHT` rows;
  2. delete its `STAY_NIGHT` rows and insert one per new night, priced from `ROOM_RATE` (same SQL shape as `02_data.sql` and M1's procedure);
  3. insert a `RESERVATION_CHANGE` row: old/new category, old/new check-in and check-out from `deleted`/`inserted`, `price_difference` = new total - old total, `changed_at = SYSDATETIME()`.
- Tables: reads `inserted`, `deleted`, `RESERVATION`, `ROOM_RATE`; writes `STAY_NIGHT`, `RESERVATION_CHANGE`. This is the W6 "audit" pattern (`labs/lab7.sql` Q2) plus "make changes to other tables" (W6 s21).
- Why a trigger and not only a procedure: the change is logged whatever path changes the dates (a front-desk UPDATE, a script, another procedure).

## 3. Optimisation strategy (W10): combining 1:1 relationships, simulated in `GSHG_OPT` (decided, P5)

**Decision (P5, Cai, 19 Dec): combine the 1:1 CANCELLATION and NO_SHOW into RESERVATION, in `GSHG_OPT` only.** The base `GSHG` keeps the D6 subtypes. The optimisation is simulated in the separate database `GSHG_OPT` (D13; lecture 29 Oct: "use a separate database to simulate"). This is the lecturer's first technique, "combine 1:1 relationships" (W10 s9-10, "two relations combined into one"; 9 Dec 0:07). Rejected options, one line: a repeating-group count table (needs a second trigger to explain) and a clustered index (not a W10 denormalisation technique).
- Where: `M4_Changes_Cancellations_NoShows/M4_optimisation.sql`, starting `USE GSHG_OPT;`, shaped like `M1_optimisation.sql`: undo (rerun safety) -> BEFORE query -> apply -> AFTER query -> PASS checks. `M4_objects.sql` holds no optimisation DDL.
- Apply: add `outcome_at DATETIME2(0) NULL` and `outcome_charge DECIMAL(10,2) NULL` to RESERVATION; fill them from CANCELLATION (`cancelled_at`, `charge_amount`) and NO_SHOW (`recorded_at`, `charge_amount`); add `CHECK ((status IN (N'Cancelled', N'NoShow')) = (outcome_at IS NOT NULL))` written as two `OR` branches. The status stays the discriminator, so disjointness still holds (one row per reservation). Leave the subtype tables in place in the copy (the before query needs them); the after query reads RESERVATION only.
- Frequent query measured: xxvi (cancellations by hotel and month, ROLLUP) or xxii; BEFORE joins CANCELLATION to RESERVATION, AFTER reads RESERVATION alone. `GSHG_OPT` has generated cancellations (about 10%) and no-shows (about 3%) in 2024-2025 (`sql/opt/01_volume_data.sql`), so pick 2025.
- Trade-off to write up (9 Dec lecture): gain = one join less on every outcome report; loss = two mostly-NULL columns on every active reservation (wasted space, the NULL issues of 24 Sep), and the subtype's own constraints move into a CHECK. Say why the base design keeps the subtypes anyway (EER, D6).
- PASS checks in the file: same rows before and after; every Cancelled/NoShow reservation has `outcome_at`, no other does.

Fallback if Melvin has no commit by 29 Dec: same file, Lim drafts it (D2). Distinct from M1 (duplicating an FK), M2 (precompute derived data) and M5 (partitioning).

## 4. Queries xxii-xxviii (`M4_queries.sql`)

Plain SELECT and JOIN (ROLLUP/CUBE in xxvi); window functions allowed but not required (22 Oct 0:56); no procedure or trigger calls. Parameters `DECLARE`d at the top; copy M1's block-comment layout.
**Every query must return rows on the base data** (01+02, no volume rows), or the lecturer assumes it is wrong (22 Oct 0:48; he named "cancelled under 48 hours" as an example). The expected results below are on base data; if a query returns nothing, ask Lim for a seed row.

| # | Question (brief) | Output shape | Tables | Hints | Expected (seed) |
|---|---|---|---|---|---|
| xxii | Reservations cancelled < 48 h before scheduled check-in, with the charge | reservation_id, guest, hotel, first check-in, cancelled_at, hours_notice, charge (RM) | CANCELLATION, RESERVATION, STAY, GUEST, HOTEL | First check-in = `MIN(scheduled_checkin)` per reservation (derived table or `CROSS APPLY`); late = `cancelled_at > DATEADD(HOUR, -48, first_checkin)`; show the stored `charge_amount` | 1011 (RM 380.00, 29 h), 1014 (715.00, 18 h), 1015 (198.00, 10 h); 1013 at exactly 48 h is excluded |
| xxiii | Original and revised stay dates for reservations changed in a month | reservation_id, stay_id, old check-in/out, new check-in/out, old/new category, price difference, changed_at | RESERVATION_CHANGE, STAY, ROOM_CATEGORY (twice) | `@month_start`, filter `changed_at >= @month_start AND changed_at < DATEADD(MONTH, 1, @month_start)` (sargable) | Oct 2026: 1019 (stay 5020) 8-12 Feb 2027 -> 10-14 Feb 2027, difference 0.00 |
| xxiv | Guests who cancelled more than one reservation | guest_id, full_name, cancellations | GUEST, RESERVATION, CANCELLATION | Guest = the booker (`booker_id`); `GROUP BY ... HAVING COUNT(*) > 1` | Guest 18 Farah Nabila, 2 |
| xxv | No-shows per hotel in a date range, highest first | hotel, no_shows | NO_SHOW, RESERVATION, HOTEL | Filter on `recorded_at` (half-open range); decide whether hotels with 0 appear (LEFT JOIN) and say why; `ORDER BY no_shows DESC, hotel` | 2026: Bangkok 1, Kuala Lumpur 1 |
| xxvi | Cancellation counts by hotel and month for a year, hotel subtotals, grand total. **ROLLUP or CUBE** (7 marks) | hotel, month, cancellations; subtotal/grand-total rows labelled with `GROUPING()` | CANCELLATION, RESERVATION, HOTEL | Month of `cancelled_at`; `GROUP BY ROLLUP (h.name, MONTH(c.cancelled_at))`; label NULL rows (copy M1 query v); `DATENAME(MONTH, ...)` for readability | 2026: KL Feb 1, Apr 1 (subtotal 2); Penang Jun 1; Singapore Jul 1; Bangkok Sep 1; grand total 5 |
| xxvii | Hotel with the highest cancellation rate for a year; state how the rate is calculated | hotel, reservations, cancelled, rate_pct | RESERVATION, HOTEL | **Definition (GLOSSARY, P6):** reservations created in the year (`created_at`), any status including no-shows; rate = those now `Cancelled` / all of them x 100. Write the formula in the query comment and the report. `TOP (1) WITH TIES ... ORDER BY rate DESC`. Cast to DECIMAL before dividing (integer division gives 0) | 2026: Bangkok 1 of 3 = 33.33% (Penang 25.00, KL 22.22, Singapore 20.00). Note: by first check-in year instead, Bangkok and Penang tie at 33.33% |
| xxviii | Your own query on changes, cancellations or no-shows | your choice | | Default from design-review: average lead time (hours between `created_at` and `cancelled_at`) and share of late cancellations per hotel. Say what decision it supports (the 48-hour policy) | |

## 5. Tests (written first)

`M4_Changes_Cancellations_NoShows/M4_tests.todo.sql` holds tests 1-15 in M1's format; you add tests 16-17 for `usp_RecordNoShow`, so the total is **17**. They fail now. The `.todo.sql` name keeps them out of `scripts/verify.sh` (which runs only `*_tests.sql`) so CI stays green; `git mv` the file over `M4_tests.sql` in your PR once the objects exist. Do not weaken a test; if the spec is wrong, ask Lim.

| Test | Object | Case |
|---|---|---|
| 1, 2 | CK_RESERVATION_status | unknown status rejected; listed status accepted |
| 3 | fn_CancellationCharge | 18 h before = 418.00; exactly 48 h = 0.00; a month before = 0.00 |
| 4, 5 | usp_CancelReservation | late (1019, RM 418.00, status and subtype row written); early (1020, 0.00) |
| 6, 7 | usp_CancelReservation | checked-out reservation and cancelling after check-in time rejected (`cannot be cancelled`), nothing changed |
| 8, 9 | trigger | date change (+572.00, 4 nights) and category change Family -> Suite (+1254.00) logged and re-priced |
| 10 | trigger | unrelated column update not logged |
| 11, 12 | trigger | finished stay (`cannot be changed`) and dates with no rate (`no rate`) rejected |
| 13 | trigger | two stays changed in one UPDATE give two log rows |
| 14, 15 | CK_RESERVATION_CHANGE_real | no-op change row rejected; constraint trusted over the seed changes |
| 16 | usp_RecordNoShow | a Confirmed reservation after the hotel's check-in deadline: status `NoShow`, `NO_SHOW` row, charge = `noshow_charge_pct` of the booked nights, OUTPUT matches (you write it; pick a seed reservation and say which) |
| 17 | usp_RecordNoShow | before the deadline, and a Checked Out reservation: rejected (`deadline`, `cannot be a no-show`), nothing changed (you write it) |

The optimisation checks are in `M4_optimisation.sql` and run in `GSHG_OPT`, not in the tests file.

## 6. Viva questions you should be able to answer
1. Why is a cancellation a separate table and not a few nullable columns in RESERVATION? (EER subtype, D6; W2 s17-29.)
2. Why must the status change come before the CANCELLATION insert? What stops a reservation being both cancelled and a no-show?
3. Walk through 1013: why is cancelling exactly 48 hours before free?
4. Why charge `STAY_NIGHT.rate_charged` and not the current `ROOM_RATE`?
5. Your trigger fires for an UPDATE of 2 stays. How are both logged? What does `IF UPDATE(col)` do and why is it needed with M1's trigger?
6. How is `price_difference` calculated, and what happens to the nights?
7. Why `fn_CancellationCharge` as a function and not inside the procedure?
8. In xxvi, what are the NULL rows and how does `GROUPING()` label them? Why ROLLUP and not CUBE?
9. State the cancellation-rate formula in xxvii. Why that denominator? What changes if you use check-in year?
10. Which W10 technique is yours, why is it different from the other members', and what is the cost? Why is it in `GSHG_OPT` while the demo database keeps the subtypes?

### Live-modify drills (the lecturer may ask you to change code in the demo; 22 Oct 0:18, 24 Nov 1:13)
Rehearse each on your own laptop with the full script set loaded; know the exact line and rerun the relevant test.
1. "Make the late-cancellation window 24 hours": change `-48` in `fn_CancellationCharge`; rerun test 3 and query xxii and explain which reservations change.
2. "Charge 50% of the first night instead of 100%": edit the function's return; rerun tests 3-4.
3. "Also allow cancelling a Checked In reservation": edit the procedure's status check; explain why that breaks the no-show rule.
4. "Do not log changes made by the system user" / "log only date changes": edit the trigger's `IF UPDATE(...)` list; rerun tests 8-10.
5. "Show only 2026 in xxvi" or "use CUBE instead of ROLLUP": change the parameter or the GROUP BY and explain the extra rows.

## 7. Definition of done
- [ ] `M4_objects.sql`: CK_RESERVATION_status, CK_RESERVATION_CHANGE_real, fn_CancellationCharge, usp_CancelReservation, usp_RecordNoShow, trg_Stay_LogChange; rerunnable; header comments; no optimisation DDL.
- [ ] `M4_optimisation.sql` (`USE GSHG_OPT`): combined outcome columns, before/after, PASS checks; verify runs it.
- [ ] `M4_tests.todo.sql` renamed to `M4_tests.sql`, with tests 16-17 added (17 in all); every test PASS; `scripts/verify.sh` (or `.ps1`) prints `VERIFY OK` locally and in CI.
- [ ] Optimisation evidence saved in `M4_Changes_Cancellations_NoShows/results/`.
- [ ] Queries xxii-xxviii run on base data and **each returns rows**; results saved; none calls a procedure or trigger.
- [ ] `gshg-sql-review` pass with no Blocking findings.
- [ ] Report sections, labelled with your name, written in `report/`: `2.5.4-M4-optimisation-strategy.md`, `2.6.4-M4-design.md`, `3.3.4-M4-optimisation.md`, `3.4.4-M4-constraints-triggers.md`, `3.5.4-M4-tsql-features.md`, `3.6.4-M4-queries.md`, `reflections/M4-reflection.md`. Design sections have no SQL; implementation sections show the code, test data before/after and each query with its result grid.
- [ ] Every query and test shown in the report is wrapped in `-- region: <item>` and `-- endregion: <item>` comment lines (queries `q22` to `q28` for xxii-xxviii, tests `t1` to `t17`, and the optimisation run), so `scripts/capture-results.sh` can screenshot it.
- [ ] Assumptions/limitations in the report, one line each: why status `NoShow` exists and is not `Cancelled` (D6: a no-show is not a cancellation); why the extra function `fn_CancellationCharge` exists (D12).
- [ ] Viva sheet `M4_Changes_Cancellations_NoShows/M4_viva.md` with the live-modify drills, rehearsed once aloud on your own laptop.
- [ ] Fallback: no commit by 29 Dec -> Lim drafts from this spec (D2).

## 8. Open points for Lim
- Settled: the optimisation is combining 1:1 in `GSHG_OPT` (P5); the cancellation-rate definition is in `GLOSSARY.md` (P6).
- Done: cancellation and no-show volume is in `sql/opt/01_volume_data.sql` (`GSHG_OPT` only).
- Multi-room late-cancellation charge: earliest single night (as seeded) or each room's first night.
