# M2 spec: Guests and room occupancy

Owner slot: **M2 Brosnan**. Folder: `M2_Guests_Occupancy/`. Drafted 18 Dec 2026 for Lim to review; posted as an issue from `M2-issue.md` (D10).
Read first: `AGENTS.md`, `GLOSSARY.md` (age band, active stay), `docs/sql-conventions.md`, the `member-slot` skill, and `M1_Reservations_Availability/` as the worked example.

Dates: first commit by **29 Dec** (D2 fallback cut-off: no commit by then means Lim drafts the slot and you learn it from a viva sheet). Slot done by **2 Jan** (D1: hand-in 10 Jan; demo-ready by 3 Jan because presentations may start the week of 4 Jan).
Your 7 queries are part of the group's **28** (4 members x 7; M3 dropped).

## 1. Scope from the brief

> "Each room has a maximum occupancy, and every person staying in a room must be recorded. At least one adult aged 18 or above must be assigned to each occupied room. A child under 12 may stay at a reduced rate, while an infant under 2 may stay without an additional room charge if no extra bed is required."

Tables you work with: `GUEST`, `STAY_OCCUPANT` (who sleeps in which room), `STAY`, `ROOM` (`max_occupancy`, `is_accessible`), `RESERVATION`, `HOTEL`. The child rate itself is already priced by the base view `vw_StayNightCharge`; do not re-implement it.

Age bands (GLOSSARY, `design/erd.md` assumptions 5-7). Age = whole years on the stay's check-in date, birthday counted correctly (not `DATEDIFF(YEAR, ...)`, which overstates age before the birthday):

| Category | Age | Notes |
|---|---|---|
| Infant | 0-1 | free unless an extra bed is needed |
| Child | 2-11 | pays `child_rate_pct` |
| Teen | 12-17 | not an adult, not a child: cannot be the required adult, pays no supplement. Label `Teen` is settled (P6, GLOSSARY). |
| Adult | 18+ | at least one per occupied room |

Infants count towards `max_occupancy` (every person staying must be recorded; seed stay 5025 is "3/3" with an infant).

## 2. Objects (design part: functional description; implementation part: code)

All go in `M2_objects.sql`, rerunnable, each with a header comment: owner slot, business rule (quote the brief), inputs, tables, errors.

### 2.1 Constraints (two; the lecturer gives more marks for more than one, 29 Oct 0:02)
- **`CK_GUEST_dob`**: ages are worked out from the date of birth, so it must be a real past date. `CHECK (dob <= CAST(GETDATE() AS DATE) AND dob >= '1900-01-01')` on `GUEST`.
- **`CK_GUEST_email`**: "every person staying must be recorded", and the booker must be reachable: `CHECK (email IS NULL OR email LIKE N'%_@_%._%')`. NULL stays allowed because children have no email (the nullable column is justified in `design/erd.md`). All seed guests pass (checked 18 Dec).
- For each: `ALTER TABLE GUEST DROP CONSTRAINT IF EXISTS ...;` then `ALTER TABLE GUEST WITH CHECK ADD CONSTRAINT ...` (Lab 3 style).
- Viva angle: why a CHECK (single row) and not a trigger; why `LIKE` is only a shape check, not real validation; the composite PK on `STAY_OCCUPANT` already stops the same guest being in one room twice.

### 2.2 Function (D12): `dbo.fn_AgeCategory(@dob DATE, @on_date DATE) RETURNS NVARCHAR(10)`
- Returns `Infant`, `Child`, `Teen` or `Adult` from whole years on `@on_date`.
- Correct age: `(CONVERT(INT, CONVERT(CHAR(8), @on_date, 112)) - CONVERT(INT, CONVERT(CHAR(8), @dob, 112))) / 10000` (the base view uses the same idiom), or `DATEDIFF(YEAR, ...)` minus 1 when the birthday has not come yet.
- Used by the procedure, the trigger, query xi/xii and the optimisation backfill: one definition of the age bands instead of several copies.
- Why a function and not a procedure: it returns one value and can be called inside `SELECT`/`UPDATE`/`WHERE`; a procedure cannot.

### 2.3 Optimisation strategy (W10): precompute derived data, simulated in `GSHG_OPT`
- Where: the separate optimisation database `GSHG_OPT` (D13; lecture 29 Oct: "use a separate database to simulate"), never the base `GSHG`. File `M2_Guests_Occupancy/M2_optimisation.sql`, starting `USE GSHG_OPT;`, shaped like `M1_optimisation.sql`: undo (rerun safety) -> BEFORE query -> apply -> AFTER query -> PASS checks. `M2_objects.sql` holds no optimisation DDL.
- What: `STAY_OCCUPANT.age_category NVARCHAR(10) NULL` with `CHECK (age_category IN (N'Infant', N'Child', N'Teen', N'Adult'))`, fixed at the stay's check-in date. It is derived from `GUEST.dob` (GUEST 1:* STAY_OCCUPANT) and `STAY.scheduled_checkin`, so query xii reads it directly instead of joining `GUEST` and computing an age per row. The technique name, used everywhere in the report and the code comments, is **precompute derived data** (W10 slide 20, Table 18.1: `lectures/W10 Optimization Strategy.md:115-117`). It is not slide 11 ("duplicating non-key attributes in 1:*", `:63`), because `age_category` is calculated from `dob` and the check-in date, not copied from the parent row.
- Apply step: add the column, backfill with `fn_AgeCategory` (create the function in `GSHG_OPT` too, or inline the age expression), and a small AFTER INSERT trigger on `STAY_OCCUPANT` in `GSHG_OPT` that fills it (the sync cost). Known limit to state in the report: if a stay's check-in date later moves across a birthday (M4's date change) or a dob is corrected, the stored category is stale; say how you would handle it.
- Trade-off to write up (9 Dec lecture): gain = no GUEST join or per-row age calculation; loss = redundancy, an extra write per occupant, a stale-value risk.
- Distinct from M1 (duplicating an FK), M4 (combining 1:1) and M5 (partitioning).
- Evidence (`results/optimisation_query_xii.txt`, the output of `M2_optimisation.sql`): run query xii BEFORE (age from `GUEST.dob` with the join) and AFTER (reads `age_category`) for a 2025 date (about 2,000 generated occupants in `GSHG_OPT`). `SET STATISTICS IO, TIME ON` (Lab 9/10 idiom) and the actual execution plan; record logical reads per table and the plan shape. PASS checks: same rows both ways; no NULL `age_category`; samples 5002/4 Child, 5002/5 Infant, 5004/9 Teen, 5010/16 Adult (moved here from the base tests).

### 2.4 Stored procedure (W5): `usp_AddOccupant`
- `@stay_id INT, @guest_id INT, @age_category NVARCHAR(10) OUTPUT`; returns 0 on success.
- Checks, each with its own `RAISERROR(..., 16, 1)` and `RETURN` before any write:
  - stay exists;
  - guest exists;
  - the stay's reservation is open (status `Pending`, `Confirmed` or `Checked In`; this is stricter than the GLOSSARY "active stay", because a finished stay takes no new occupants), else message contains **`not active`**;
  - guest is not already in that room (message contains `already`).
- Then, in one transaction: insert into `STAY_OCCUPANT`; set `@age_category = dbo.fn_AgeCategory(dob, CAST(scheduled_checkin AS DATE))`. Capacity and adult rules are left to the trigger so they hold on every path.
- Tables: reads `STAY`, `RESERVATION`, `GUEST`; writes `STAY_OCCUPANT`.

### 2.5 Trigger (W6): `trg_StayOccupant_Rules` (AFTER INSERT, UPDATE, DELETE on `STAY_OCCUPANT`)
- Step 1: for every stay touched (`inserted` UNION `deleted`) that has an assigned room: occupants <= `ROOM.max_occupancy`, else message contains **`maximum occupancy`**. Stays with `room_id IS NULL` are skipped (no room yet).
- Step 2: every touched stay that still has at least one occupant has at least one `Adult` (by `dbo.fn_AgeCategory(g.dob, CAST(s.scheduled_checkin AS DATE))`), else message contains **`adult`**. A room emptied completely is fine.
- Multi-row safe: work on sets (`GROUP BY stay_id ... HAVING`), no scalar variables read from `inserted` except to build the message with `TOP (1)` (M1 pattern).
- Reject path: `ROLLBACK TRANSACTION;` then `RAISERROR`, then `RETURN` (sql-conventions; rollback first so it runs even under the caller's TRY/CATCH).
- Consequence to explain: the first person put into a room must be an adult (or insert the whole room in one statement).
- Not covered (say so in the viva): moving a stay to a smaller room via `STAY.room_id` is not re-checked by this trigger.

## 3. Queries viii-xiv (`M2_queries.sql`)

In every query below, "active" means the GLOSSARY definition (`r.status NOT IN (N'Cancelled', N'NoShow')`), so Checked Out stays count. The procedure's list in 2.4 is a different, stricter rule called "open".

Plain SELECT and JOIN (with GROUP BY, subqueries; ROLLUP/CUBE in xii); window functions are allowed but not required, the lecturer only said "select, join" (22 Oct 0:56). Calling your function is fine; no procedure or trigger calls inside a query. Parameters `DECLARE`d at the top of each block; "today" is `@as_of DATE = '2026-10-19'`. Copy M1's block-comment layout.
**Every query must return rows on the base data** (01+02, no volume rows), or the lecturer assumes it is wrong (22 Oct 0:48). The expected results below are on base data; if your query returns nothing, ask Lim for a seed row rather than changing the question.

| # | Question (brief) | Output shape | Tables | Hints | Expected (seed) |
|---|---|---|---|---|---|
| viii | Each guest's ID, name, total completed stays; most frequent first | guest_id, full_name, completed_stays; ORDER BY completed_stays DESC, guest_id | GUEST, STAY_OCCUPANT, STAY, RESERVATION | Completed stay = reservation `Checked Out` and the stay has `actual_checkout` (GLOSSARY, P6). Count stays the guest slept in (STAY_OCCUPANT), not bookings made. Decide: include guests with 0 (LEFT JOIN) or not; say why. | Guest 1 first with 2 |
| ix | Names and ages of guests for a given reservation and room | full_name, age (years on check-in date) | STAY_OCCUPANT, GUEST, STAY, ROOM | `@reservation_id`, `@room_no` (or room_id); correct-birthday age, not `DATEDIFF(YEAR)` | 1003 / room 401: Lim Chee Keong 47, Lim Hui Min 15, Lim Jia Le 10 |
| x | Room assignments where occupants reach max occupancy | reservation_id, stay_id, hotel, room_no, occupants, max_occupancy | STAY, ROOM, STAY_OCCUPANT, HOTEL | `GROUP BY ... HAVING COUNT(*) >= max_occupancy`; decide whether cancelled stays count (recommend active only and say so) | 8 stays: 5001, 5003, 5004, 5005, 5010, 5020, 5021, 5025 |
| xi | Reservations with at least one child and at least one adult | reservation_id, booker, children, adults | RESERVATION, STAY, STAY_OCCUPANT, GUEST (`fn_AgeCategory`) | Conditional counts `SUM(CASE ...)` + `HAVING`, or two `EXISTS`. Child = 2-11 (an infant is not counted as a child; state it). Counted across all rooms of the reservation | 1002, 1003, 1021 |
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
| 4, 12 | CK_GUEST_email | malformed email rejected; NULL email (a child) accepted, and a direct child insert next to an adult accepted |
| 5, 6 | usp_AddOccupant | child added with OUTPUT `Child`; cancelled stay rejected (`not active`), nothing saved |
| 7, 11 | trigger | over max occupancy (single and multi-row) rejected |
| 8, 9, 13 | trigger | last adult removed; teen as only "adult"; child first into an empty room: all rejected (`adult`) |
| 10 | trigger | guest who turns 18 on check-in day is the adult |

The optimisation checks (backfill, no NULLs, same rows before/after) are in `M2_optimisation.sql` and run in `GSHG_OPT`, not in the tests file.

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
11. Why is your optimisation in `GSHG_OPT` and not in the demo database? What would change if you applied it to `GSHG`?

### Live-modify drills (the lecturer may ask you to change code in the demo; 22 Oct 0:18, 24 Nov 1:13)
Rehearse each on your own laptop with the full script set loaded; know the exact line to change and rerun the relevant test.
1. "Make the adult age 21": change the `Adult` boundary in `fn_AgeCategory`; rerun tests 3, 9, 10 and say which now fail and why.
2. "Allow one person over `max_occupancy` for a baby cot": change the trigger's `HAVING COUNT(*) > max_occupancy` to ignore infants; rerun test 7.
3. "Also reject guests with no phone number": add a third CHECK (`phone IS NOT NULL`), see it fail `WITH CHECK` if any seed guest lacks one, and explain `WITH NOCHECK`.
4. "Show only Kuala Lumpur in query xii" / "add a column for teens in query xi": edit the WHERE or add a `SUM(CASE ...)` and rerun.

## 6. Definition of done
- [ ] `M2_objects.sql`: CK_GUEST_dob, CK_GUEST_email, fn_AgeCategory, usp_AddOccupant, trg_StayOccupant_Rules; rerunnable; header comments; no optimisation DDL.
- [ ] `M2_optimisation.sql` (`USE GSHG_OPT`): age_category column, backfill, sync trigger, before/after query xii, PASS checks; verify runs it.
- [ ] `M2_tests.todo.sql` renamed to `M2_tests.sql`; every test PASS; `scripts/verify.sh` (or `.ps1`) prints `VERIFY OK` locally and in CI.
- [ ] Optimisation evidence saved in `M2_Guests_Occupancy/results/` (before/after reads and plans in `GSHG_OPT`).
- [ ] Queries viii-xiv run on base data (01+02) and **each returns rows**; results saved (`results/M2_queries_output.txt`); none calls a procedure or trigger.
- [ ] `gshg-sql-review` pass with no Blocking findings.
- [ ] Report sections, labelled with your name (`docs/documentation-style.md`), written in `report/`: `2.5.2-M2-optimisation-strategy.md`, `2.6.2-M2-design.md`, `3.3.2-M2-optimisation.md`, `3.4.2-M2-constraints-triggers.md`, `3.5.2-M2-tsql-features.md`, `3.6.2-M2-queries.md`, `reflections/M2-reflection.md`. Design sections have no SQL; implementation sections show the code, test data before/after and each query with its result grid.
- [ ] Every query and test shown in the report is wrapped in `-- region: <item>` and `-- endregion: <item>` comment lines (queries `q8` to `q14` for viii-xiv, tests `t1` to `t13`, and the optimisation run), so `scripts/capture-results.sh` can screenshot it.
- [ ] Assumptions/limitations in the report, one line each: why `Teen` exists (the brief names only adult, child and infant; ages 12-17 need a category so every occupant has one); why the extra function `fn_AgeCategory` exists (D12).
- [ ] Viva sheet `M2_Guests_Occupancy/M2_viva.md` with the live-modify drills, rehearsed once aloud on your own laptop.
- [ ] Fallback: no commit by 29 Dec -> Lim drafts from this spec (D2); you still own the viva.

## 7. Open points for Lim
None. "Completed stay" and the `Teen` label are settled in GLOSSARY (P6).
