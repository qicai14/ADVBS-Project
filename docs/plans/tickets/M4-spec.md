# M4 spec: Changes, cancellations and no-shows

Owner slot: **M4 Melvin**. Folder: `M4_Changes_Cancellations_NoShows/`. Drafted 18 Dec 2026 for Lim to review; posted as an issue from `M4-issue.md` (D10).
Read first: `AGENTS.md`, `GLOSSARY.md` (cancellation, no-show, active stay), `design/erd.md` section 2 (the EER outcome subtypes), `docs/sql-conventions.md`, the `member-slot` skill, and `M1_Reservations_Availability/` as the worked example.

Dates: first commit by **29 Dec** (D2 fallback cut-off). Slot done by **2 Jan** (D1).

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

### 2.1 Constraint: `CK_RESERVATION_status`
- `CHECK (status IN (N'Pending', N'Confirmed', N'Checked In', N'Checked Out', N'Cancelled', N'NoShow'))` on `RESERVATION`. The base schema leaves this list to you (`01_tables.sql` comment). `NoShow` is added to the brief's five values because of D6.
- `DROP CONSTRAINT IF EXISTS`, then `ALTER TABLE ... WITH CHECK ADD CONSTRAINT`.
- Viva angle: the status is also the EER discriminator; without this list a typo such as `Canceled` would silently make a reservation "active" again.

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
- Optional, not required: `usp_RecordNoShow` (charge = `noshow_charge_pct` of the booked room charge, only after the hotel's `checkin_deadline` on the check-in date).

### 2.4 Trigger (W6): `trg_Stay_LogChange` (AFTER UPDATE on `STAY`)
- Fires on work only when `UPDATE(scheduled_checkin) OR UPDATE(scheduled_checkout) OR UPDATE(category_id)`, and only for rows whose values really differ between `deleted` and `inserted`.
- Rejects (rollback, then error):
  - the reservation is not `Pending` or `Confirmed`: message contains **`cannot be changed`** (a finished, cancelled or no-show stay is history);
  - a new night has no `ROOM_RATE` for the hotel, new category and rate plan: message contains **`no rate`**.
- Otherwise, for each changed stay (set-based, multi-row safe):
  1. old price = `SUM(rate_charged)` of its current `STAY_NIGHT` rows;
  2. delete its `STAY_NIGHT` rows and insert one per new night, priced from `ROOM_RATE` (same SQL shape as `02_data.sql` and M1's procedure);
  3. insert a `RESERVATION_CHANGE` row: old/new category, old/new check-in and check-out from `deleted`/`inserted`, `price_difference` = new total - old total, `changed_at = SYSDATETIME()`.
- Tables: reads `inserted`, `deleted`, `RESERVATION`, `ROOM_RATE`; writes `STAY_NIGHT`, `RESERVATION_CHANGE`. This is the W6 "audit" pattern (`labs/lab7.sql` Q2) plus "make changes to other tables" (W6 s21).
- Why a trigger and not only a procedure: the change is logged whatever path changes the dates (a front-desk UPDATE, a script, another procedure).

## 3. Optimisation strategy (W10): DECISION FOR LIM

The October plan was **combining 1:1 relationships**: merge `CANCELLATION` and `NO_SHOW` into `RESERVATION` columns. That contradicts D6 and `design/erd.md` v2, which keep them as EER disjoint subtypes with their own tables. The five W10 techniques are taken as: M1 duplicating FK attributes, M2 duplicating non-key attributes, M5 partitioning. Options:

| | Option | What M4 builds | Pros | Cons |
|---|---|---|---|---|
| A | **Introducing repeating groups** (W10 s17) | `CANCELLATION_MONTHLY (hotel_id, yr, m01 ... m12)`: one row per hotel and year, a fixed group of 12 monthly counts, kept up to date by an AFTER INSERT/DELETE trigger on `CANCELLATION`. Queries xxvi/xxvii read 4 rows per year instead of scanning and grouping every cancellation. | The last unused W10 technique, so the group covers all five distinct strategies. Fits s17's conditions: the number of items (12 months) is known and static. Leaves D6 untouched. | A second trigger for M4 to explain. The group exceeds s17's "typically not more than 10" guide. Derived data can drift if the trigger is bypassed. xxvi must still show ROLLUP, so the "after" version unpivots the 12 columns (`CROSS APPLY (VALUES ...)`), which is harder to read. |
| B | **Combining 1:1 relationships**, adjusted to D6 | Keep the EER subtypes in the design, but implement them as one table `RESERVATION_OUTCOME (reservation_id PK, status 'Cancelled' or 'NoShow', outcome_at, charge_amount)`, still FK `(reservation_id, status)`. Cancellation-rate and no-show queries read one table. | Literally the technique W10 names (s9-10, and s5 "two relations combined into one"). Disjointness still holds (one row per reservation, status discriminator). | Changes the base schema Lim owns and contradicts the ERD v2 figure; the gain is small (the two tables are already narrow). The marker may read it as undoing the EER design. |
| C | **Clustered index on the date column** (Lab 10) | Rebuild `CANCELLATION` and `NO_SHOW` with a non-clustered PK and a clustered index on `cancelled_at` / `recorded_at`, so year/month queries become range seeks. | Easiest to build and explain; taught in Lab 10 with the same `SET STATISTICS IO` evidence; no new data to keep in sync. | Not one of the five W10 denormalisation techniques; `CLAUDE.md` says "optimisation strategy = W10 denormalisation", so it risks marks. |

**Recommendation: A**, with C as the fallback if Melvin has no commit by 29 Dec. Whichever is chosen:
- Evidence: `M4_Changes_Cancellations_NoShows/results/optimisation_query_xxvi.sql` + `.txt`, before/after with `SET STATISTICS IO, TIME ON` and the actual plan, same result rows.
- **Volume gap:** `03_volume_data.sql` has no cancellations or no-shows, so any before/after on M4 queries compares 5 rows. Lim to add generated cancelled (about 10-15%) and no-show (about 3%) reservations in 2024-2025 to `03_volume_data.sql`; they do not touch the 2026 scenario answers. Until then M4 can generate rows inside a rolled-back transaction in the evidence script.
- Add an acceptance test for the chosen strategy to the tests file (e.g. A: cancelling 1019 adds 1 to KL 2027 m02).

## 4. Queries xxii-xxviii (`M4_queries.sql`)

Plain SQL only (no procedure or trigger calls; 17 Nov tips 05:39). Parameters `DECLARE`d at the top; copy M1's block-comment layout. Expected results on 01+02+03 data.

| # | Question (brief) | Output shape | Tables | Hints | Expected (seed) |
|---|---|---|---|---|---|
| xxii | Reservations cancelled < 48 h before scheduled check-in, with the charge | reservation_id, guest, hotel, first check-in, cancelled_at, hours_notice, charge (RM) | CANCELLATION, RESERVATION, STAY, GUEST, HOTEL | First check-in = `MIN(scheduled_checkin)` per reservation (derived table or `CROSS APPLY`); late = `cancelled_at > DATEADD(HOUR, -48, first_checkin)`; show the stored `charge_amount` | 1011 (RM 380.00, 29 h), 1014 (715.00, 18 h), 1015 (198.00, 10 h); 1013 at exactly 48 h is excluded |
| xxiii | Original and revised stay dates for reservations changed in a month | reservation_id, stay_id, old check-in/out, new check-in/out, old/new category, price difference, changed_at | RESERVATION_CHANGE, STAY, ROOM_CATEGORY (twice) | `@month_start`, filter `changed_at >= @month_start AND changed_at < DATEADD(MONTH, 1, @month_start)` (sargable) | Oct 2026: 1019 (stay 5020) 8-12 Feb 2027 -> 10-14 Feb 2027, difference 0.00 |
| xxiv | Guests who cancelled more than one reservation | guest_id, full_name, cancellations | GUEST, RESERVATION, CANCELLATION | Guest = the booker (`booker_id`); `GROUP BY ... HAVING COUNT(*) > 1` | Guest 18 Farah Nabila, 2 |
| xxv | No-shows per hotel in a date range, highest first | hotel, no_shows | NO_SHOW, RESERVATION, HOTEL | Filter on `recorded_at` (half-open range); decide whether hotels with 0 appear (LEFT JOIN) and say why; `ORDER BY no_shows DESC, hotel` | 2026: Bangkok 1, Kuala Lumpur 1 |
| xxvi | Cancellation counts by hotel and month for a year, hotel subtotals, grand total. **ROLLUP or CUBE** (7 marks) | hotel, month, cancellations; subtotal/grand-total rows labelled with `GROUPING()` | CANCELLATION, RESERVATION, HOTEL | Month of `cancelled_at`; `GROUP BY ROLLUP (h.name, MONTH(c.cancelled_at))`; label NULL rows (copy M1 query v); `DATENAME(MONTH, ...)` for readability | 2026: KL Feb 1, Apr 1 (subtotal 2); Penang Jun 1; Singapore Jul 1; Bangkok Sep 1; grand total 5 |
| xxvii | Hotel with the highest cancellation rate for a year; state how the rate is calculated | hotel, reservations, cancelled, rate_pct | RESERVATION, HOTEL | **Proposed definition (GLOSSARY TODO, Lim to confirm):** reservations created in the year (`created_at`), any status including no-shows; rate = those now `Cancelled` / all of them x 100. Write the formula in the query comment and the report. `TOP (1) WITH TIES ... ORDER BY rate DESC`. Cast to DECIMAL before dividing (integer division gives 0) | 2026: Bangkok 1 of 3 = 33.33% (Penang 25.00, KL 22.22, Singapore 20.00). Note: by first check-in year instead, Bangkok and Penang tie at 33.33% |
| xxviii | Your own query on changes, cancellations or no-shows | your choice | | Default from design-review: average lead time (hours between `created_at` and `cancelled_at`) and share of late cancellations per hotel. Say what decision it supports (the 48-hour policy) | |

## 5. Tests (written first)

`M4_Changes_Cancellations_NoShows/M4_tests.todo.sql` holds 13 acceptance tests in M1's format. They fail now. The `.todo.sql` name keeps them out of `scripts/verify.sh` (which runs only `*_tests.sql`) so CI stays green; `git mv` the file over `M4_tests.sql` in your PR once the objects exist. Do not weaken a test; if the spec is wrong, ask Lim.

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
10. Which W10 technique is yours, why is it different from the other members', and what is the cost?

## 7. Definition of done
- [ ] `M4_objects.sql`: CK_RESERVATION_status, fn_CancellationCharge, usp_CancelReservation, trg_Stay_LogChange, and the chosen optimisation; rerunnable; header comments.
- [ ] `M4_tests.todo.sql` renamed to `M4_tests.sql`, plus a test for the optimisation; every test PASS; `scripts/verify.sh` (or `.ps1`) prints `VERIFY OK` locally and in CI.
- [ ] Optimisation evidence saved in `M4_Changes_Cancellations_NoShows/results/`.
- [ ] Queries xxii-xxviii run; results saved; none calls a procedure or trigger.
- [ ] `gshg-sql-review` pass with no Blocking findings.
- [ ] Report sections (design without SQL; implementation with code, tests, queries and results), labelled with your name.
- [ ] Viva sheet `M4_Changes_Cancellations_NoShows/M4_viva.md`, rehearsed once aloud.
- [ ] Fallback: no commit by 29 Dec -> Lim drafts from this spec (D2).

## 8. Open points for Lim
- **DECISION FOR LIM:** optimisation option A, B or C (section 3). Recommended: A.
- Add cancellation and no-show volume to `03_volume_data.sql` (section 3).
- Confirm the cancellation-rate definition (created-year cohort) in `GLOSSARY.md`.
- Multi-room late-cancellation charge: earliest single night (as seeded) or each room's first night.
