# M2 spec: Guests and room occupancy

Owner slot: **M2 Brosnan**. Folder: `M2_Guests_Occupancy/`. Drafted 18 Dec 2026 for Lim to review; posted as an issue from `M2-issue.md` (D10).
Read first: `AGENTS.md`, `GLOSSARY.md` (age band, active stay), `docs/sql-conventions.md`, the `member-slot` skill, and `M1_Reservations_Availability/` as the worked example.

Dates: first commit by **29 Dec** (D2 fallback cut-off: no commit by then means Lim drafts the slot and you learn it from a viva sheet). Slot done by **2 Jan** (D1).

## 1. Scope from the brief

> "Each room has a maximum occupancy, and every person staying in a room must be recorded. At least one adult aged 18 or above must be assigned to each occupied room. A child under 12 may stay at a reduced rate, while an infant under 2 may stay without an additional room charge if no extra bed is required."

Tables you work with: `GUEST`, `STAY_OCCUPANT` (who sleeps in which room), `STAY`, `ROOM` (`max_occupancy`, `is_accessible`), `RESERVATION`, `HOTEL`. The child rate itself is already priced by the base view `vw_StayNightCharge`; do not re-implement it.

Age bands (GLOSSARY, `design/erd.md` assumptions 5-7). Age = whole years on the stay's check-in date, birthday counted correctly (not `DATEDIFF(YEAR, ...)`, which overstates age before the birthday):

| Category | Age | Notes |
|---|---|---|
| Infant | 0-1 | free unless an extra bed is needed |
| Child | 2-11 | pays `child_rate_pct` |
| Teen | 12-17 | not an adult, not a child: cannot be the required adult, pays no supplement. **Your call** (glossary TODO): this spec proposes the label `Teen`; tell Lim if you choose another. |
| Adult | 18+ | at least one per occupied room |

Infants count towards `max_occupancy` (every person staying must be recorded; seed stay 5025 is "3/3" with an infant).

## 2. Objects (design part: functional description; implementation part: code)

All go in `M2_objects.sql`, rerunnable, each with a header comment: owner slot, business rule (quote the brief), inputs, tables, errors.

### 2.1 Constraint: `CK_GUEST_dob`
- Rule: ages are worked out from the date of birth, so it must be a real past date. `CHECK (dob <= CAST(GETDATE() AS DATE) AND dob >= '1900-01-01')` on `GUEST`.
- `ALTER TABLE GUEST DROP CONSTRAINT IF EXISTS CK_GUEST_dob;` then `ALTER TABLE GUEST WITH CHECK ADD CONSTRAINT ...` (Lab 3 style). All seed and volume guests pass.
- Viva angle: why a CHECK (single row, single column) and not a trigger; the composite PK on `STAY_OCCUPANT` already stops the same guest being in one room twice.

### 2.2 Function (D12): `dbo.fn_AgeCategory(@dob DATE, @on_date DATE) RETURNS NVARCHAR(10)`
- Returns `Infant`, `Child`, `Teen` or `Adult` from whole years on `@on_date`.
- Correct age: `(CONVERT(INT, CONVERT(CHAR(8), @on_date, 112)) - CONVERT(INT, CONVERT(CHAR(8), @dob, 112))) / 10000` (the base view uses the same idiom), or `DATEDIFF(YEAR, ...)` minus 1 when the birthday has not come yet.
- Used by the procedure, the trigger and the backfill: one definition of the age bands instead of four copies.
- Why a function and not a procedure: it returns one value and can be called inside `SELECT`/`UPDATE`/`WHERE`; a procedure cannot.

### 2.3 Optimisation strategy (W10): duplicating a non-key attribute in a 1:* relationship
- `STAY_OCCUPANT.age_category NVARCHAR(10) NULL` with `CHECK (age_category IN (N'Infant', N'Child', N'Teen', N'Adult'))`, fixed at the stay's check-in date. It is derived from `GUEST.dob` (GUEST 1:* STAY_OCCUPANT) and `STAY.scheduled_checkin`, so queries xi and xii and the adult rule read it directly instead of joining `GUEST` and computing an age per row (W10 s11-12, and s20 "precompute derived data").
- Add it like M1 adds `STAY.hotel_id`: `IF COL_LENGTH('dbo.STAY_OCCUPANT', 'age_category') IS NULL ALTER TABLE ... ADD ...`, then backfill with `fn_AgeCategory`.
- Kept in sync by your trigger (2.5) on every insert. Known limit to state in the report: if a stay's check-in date later moves across a birthday (M4's date change) or a dob is corrected, the stored category is stale; say how you would handle it (re-run the backfill for that stay, or a small trigger on `GUEST`/`STAY`), even if you do not build it.
- Distinct from M1 (duplicating an FK), M4 and M5.
- Evidence (`M2_Guests_Occupancy/results/optimisation_query_xii.sql` + `.txt`, like M1's `results/optimisation_query_iv.*`): run query xii twice on the full data (01, 02, 03 loaded: about 2,000 occupants): "before" computes the age from `GUEST.dob` with the join, "after" reads `age_category`. Use `SET STATISTICS IO, TIME ON` (Lab 9/10 idiom) and the actual execution plan; record logical reads per table and the plan shape (the GUEST access disappears). Same result rows both ways. Pick a date in 2025 (volume data) so the row count is meaningful. D11 ("separate database") is still open; run it in GSHG unless Lim says otherwise.

### 2.4 Stored procedure (W5): `usp_AddOccupant`
- `@stay_id INT, @guest_id INT, @age_category NVARCHAR(10) OUTPUT`; returns 0 on success.
- Checks, each with its own `RAISERROR(..., 16, 1)` and `RETURN` before any write:
  - stay exists;
  - guest exists;
  - the stay's reservation is active and not finished (status `Pending`, `Confirmed` or `Checked In`), else message contains **`not active`**;
  - guest is not already in that room (message contains `already`).
- Then, in one transaction: insert into `STAY_OCCUPANT` with `age_category = dbo.fn_AgeCategory(dob, CAST(scheduled_checkin AS DATE))`; set `@age_category`. Capacity and adult rules are left to the trigger so they hold on every path.
- Tables: reads `STAY`, `RESERVATION`, `GUEST`; writes `STAY_OCCUPANT`.

### 2.5 Trigger (W6): `trg_StayOccupant_Rules` (AFTER INSERT, UPDATE, DELETE on `STAY_OCCUPANT`)
- Step 1 (INSERT/UPDATE): fill `age_category` for the `inserted` rows from `fn_AgeCategory` (so a direct INSERT is also correct).
- Step 2: for every stay touched (`inserted` UNION `deleted`) that has an assigned room: occupants <= `ROOM.max_occupancy`, else message contains **`maximum occupancy`**. Stays with `room_id IS NULL` are skipped (no room yet).
- Step 3: every touched stay that still has at least one occupant has at least one `Adult`, else message contains **`adult`**. A room emptied completely is fine.
- Multi-row safe: work on sets (`GROUP BY stay_id ... HAVING`), no scalar variables read from `inserted` except to build the message with `TOP (1)` (M1 pattern).
- Reject path: `ROLLBACK TRANSACTION;` then `RAISERROR`, then `RETURN` (sql-conventions; rollback first so it runs even under the caller's TRY/CATCH).
- Consequence to explain: the first person put into a room must be an adult (or insert the whole room in one statement).
- Not covered (say so in the viva): moving a stay to a smaller room via `STAY.room_id` is not re-checked by this trigger.

## 3. Queries viii-xiv (`M2_queries.sql`)

Plain SQL only: SELECT, JOIN, GROUP BY, subqueries, window functions. No procedure or trigger calls inside a query (17 Nov tips 05:39). Parameters `DECLARE`d at the top of each block; "today" is `@as_of DATE = '2026-10-19'`. Copy M1's block-comment layout. Expected results below are on 01+02+03 data.

| # | Question (brief) | Output shape | Tables | Hints | Expected (seed) |
|---|---|---|---|---|---|
| viii | Each guest's ID, name, total completed stays; most frequent first | guest_id, full_name, completed_stays; ORDER BY completed_stays DESC, guest_id | GUEST, STAY_OCCUPANT, STAY, RESERVATION | Completed stay = reservation `Checked Out` and the stay has `actual_checkout` (GLOSSARY proposal; Lim to confirm). Count stays the guest slept in (STAY_OCCUPANT), not bookings made. Decide: include guests with 0 (LEFT JOIN) or not; say why. | Guest 1 first with 2 |
| ix | Names and ages of guests for a given reservation and room | full_name, age (years on check-in date) | STAY_OCCUPANT, GUEST, STAY, ROOM | `@reservation_id`, `@room_no` (or room_id); correct-birthday age, not `DATEDIFF(YEAR)` | 1003 / room 401: Lim Chee Keong 47, Lim Hui Min 15, Lim Jia Le 10 |
| x | Room assignments where occupants reach max occupancy | reservation_id, stay_id, hotel, room_no, occupants, max_occupancy | STAY, ROOM, STAY_OCCUPANT, HOTEL | `GROUP BY ... HAVING COUNT(*) >= max_occupancy`; decide whether cancelled stays count (recommend active only and say so) | 8 stays: 5001, 5003, 5004, 5005, 5010, 5020, 5021, 5025 |
| xi | Reservations with at least one child and at least one adult | reservation_id, booker, children, adults | RESERVATION, STAY, STAY_OCCUPANT (age_category) | Conditional counts `SUM(CASE ...)` + `HAVING`, or two `EXISTS`. Child = 2-11 (an infant is not counted as a child; state it). Counted across all rooms of the reservation | 1002, 1003, 1021 |
| xii | Adults, children, infants per hotel on a date; breakdown by hotel and age category, hotel subtotals, grand total. **ROLLUP or CUBE** | hotel, age_category, occupants; subtotal and grand total rows labelled with `GROUPING()` (copy M1 query v) | HOTEL, STAY, STAY_OCCUPANT, RESERVATION | A stay covers `@on_date` when `CAST(scheduled_checkin AS DATE) <= @on_date < CAST(scheduled_checkout AS DATE)` and it is active. `GROUP BY ROLLUP (hotel, age_category)`. Teens appear as their own category so totals add up | 2026-03-06: KL Adult 3, Child 1, Teen 1, KL subtotal 5, grand total 5 |
| xiii | Accessible rooms assigned to guests during a date range | hotel, room_no, reservation_id, guest(s), check-in, check-out | ROOM (`is_accessible = 1`), STAY, RESERVATION, HOTEL | Overlap with the range is half-open (GLOSSARY "Overlap"); active stays only | 2026-01-01..2026-12-31: room 201 Penang (stay 5005), room 102 KL (stay 5010) |
| xiv | Your own query on guests or occupancy | your choice | | Default from design-review: average occupants per stay by room category vs `max_occupancy` (`AVG`, maybe a window function). Say what decision it supports | |

## 4. Tests (written first)

`M2_Guests_Occupancy/M2_tests.todo.sql` holds 13 acceptance tests in M1's format (own transaction, always rolled back, `PASS n` / `FAIL n`). They fail now.

Why `.todo.sql`: `scripts/verify.sh` runs every non-stub `M*_*/M*_tests.sql`, and a `FAIL` line or a missing object turns CI red for everyone's pull requests. A `.todo.sql` name does not match that pattern, so it is never run. When your objects exist, `git mv` it over `M2_tests.sql` (the stub) in your PR; from then on CI runs it. Do not weaken a test to make it pass; if the spec is wrong, ask Lim.

| Test | Object | Case |
|---|---|---|
| 1, 2 | CK_GUEST_dob | future dob rejected; valid dob accepted |
| 3 | fn_AgeCategory | 4 birthday boundaries (11 not 12, 1 not 2, 18 on the day, 15 = Teen) |
| 4 | optimisation | `age_category` backfilled, no NULLs |
| 5, 6 | usp_AddOccupant | child added with OUTPUT `Child`; cancelled stay rejected (`not active`), nothing saved |
| 7, 11 | trigger | over max occupancy (single and multi-row) rejected |
| 8, 9, 13 | trigger | last adult removed; teen as only "adult"; child first into an empty room: all rejected (`adult`) |
| 10 | trigger | guest who turns 18 on check-in day is the adult |
| 12 | trigger | direct INSERT gets `age_category` |

## 5. Viva questions you should be able to answer
1. Why is the occupancy rule a trigger and not a CHECK constraint? (W6 s22: a CHECK sees only its own row.)
2. Your trigger fires once for a 3-row INSERT. How does it check all three rows?
3. Why `ROLLBACK` before `RAISERROR` in the trigger?
4. Why not `DATEDIFF(YEAR, dob, @date)`? Show guest 4 on 10 Jan 2026.
5. `age_category` breaks 3NF. Which W10 technique is it, what does it save, what does it cost, and what keeps it correct?
6. Why is `fn_AgeCategory` a function and not a procedure? Could the trigger call your procedure instead?
7. What happens if you insert a child before the adult? Is that the right behaviour?
8. In query xii, what do the NULL rows from ROLLUP mean, and how does `GROUPING()` label them? ROLLUP vs CUBE here?
9. How did you decide what a "completed stay" is in query viii?
10. Is a 15-year-old an adult, a child or neither in your design? Where is that written down?

## 6. Definition of done
- [ ] `M2_objects.sql`: CK_GUEST_dob, fn_AgeCategory, age_category column + backfill, usp_AddOccupant, trg_StayOccupant_Rules; rerunnable; header comments.
- [ ] `M2_tests.todo.sql` renamed to `M2_tests.sql`; every test PASS; `scripts/verify.sh` (or `.ps1`) prints `VERIFY OK` locally and in CI.
- [ ] Optimisation evidence saved in `M2_Guests_Occupancy/results/` (before/after reads and plans on volume data).
- [ ] Queries viii-xiv run on 01+02+03 data; results saved (`results/M2_queries_output.txt`); none calls a procedure or trigger.
- [ ] `gshg-sql-review` pass with no Blocking findings.
- [ ] Report sections (design: constraint, procedure, function, trigger functional descriptions and the optimisation strategy with no SQL; implementation: code, test evidence, queries with results), labelled with your name.
- [ ] Viva sheet `M2_Guests_Occupancy/M2_viva.md`, rehearsed once aloud.
- [ ] Fallback: no commit by 29 Dec -> Lim drafts from this spec (D2); you still own the viva.

## 7. Open points for Lim
- Confirm "completed stay" (GLOSSARY TODO) before viii is final; M5 uses the same definition.
- Confirm the `Teen` label for ages 12-17 (or let M2 decide, as the glossary says).
