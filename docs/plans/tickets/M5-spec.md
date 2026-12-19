# M5 spec: Billing, payments and maintenance

Owner slot: **M5 Shawn**. Folder: `M5_Billing_Payments_Maintenance/`. Drafted 18 Dec 2026 for Lim to review; posted as an issue from `M5-issue.md` (D10).
Read first: `AGENTS.md`, `GLOSSARY.md` (blocked room, money, as-of date), `design/erd.md` section 6 (assumption 8: outstanding balance), `docs/sql-conventions.md`, the `member-slot` skill, and `M1_Reservations_Availability/` as the worked example (M1's `fn_AvailableRooms` already uses the maintenance rule).

Dates: first commit by **29 Dec** (D2 fallback cut-off). Slot done by **2 Jan** (D1: hand-in 10 Jan; demo-ready by 3 Jan because presentations may start the week of 4 Jan).
Your 7 queries are part of the group's **28** (4 members x 7; M3 dropped).

## 1. Scope from the brief

> "At check-out, the final bill includes room charges, optional services, applicable discounts, and any additional charges. Payments and refunds must be recorded so that the outstanding balance can be determined. Rooms taken out of service for maintenance cannot be assigned to reservations during the maintenance period."

Tables: `BILL` (snapshot at check-out), `PAYMENT` (`pay_type` Payment or Refund), `MAINTENANCE`, `STAY`, `RESERVATION`, `RESERVATION_SERVICE`, `STAY_EXTRA`, `ADDITIONAL_CHARGE`, `RESERVATION_DISCOUNT`, `CANCELLATION`, `NO_SHOW`, view `vw_StayNightCharge` (room charge with child supplements).

**Outstanding balance** (one formula for M5 and the report, `design/erd.md` assumption 8):

    balance = bill total + cancellation charge + no-show charge - payments + refunds
    bill total = room_charge + service_charge + extra_charge + additional_charge - discount   (0 before check-out)

Additional charges and discounts must be in it. A negative balance is a deposit held. Seed checks: 1002 owes 200.00, 1017 owes 146.00, 1019 holds a 200.00 deposit (-200.00).

**Blocked room** (GLOSSARY, same as M1): a maintenance job blocks its room from `start_date` to `actual_end_date` if finished, else `expected_end_date`. M1's `fn_AvailableRooms` adds one extra step for reports: with a fixed `@as_of`, an open job whose `expected_end_date` is before `@as_of` blocks with no end. **The M5 trigger has no clock**: it uses only the job's own dates (see 2.4), so it and M1 give the same answer whenever M1 is run with the demo `@as_of = 2026-10-19`.

## 2. Objects

All in `M5_objects.sql`, rerunnable, each with a header comment: owner slot, business rule (quote the brief), inputs, tables, errors.

### 2.1 Constraints: `CK_PAYMENT_amount_type` and `CK_MAINTENANCE_dates`
- `CK_PAYMENT_amount_type`: `CHECK (amount > 0 AND pay_type IN (N'Payment', N'Refund'))` on `PAYMENT`. The direction of money is carried by `pay_type`, so a negative amount would count twice in the balance.
- `CK_MAINTENANCE_dates`: `CHECK (expected_end_date >= start_date)` on `MAINTENANCE` (the base already checks `actual_end_date`).
- Present **both** as yours: the brief asks for one, but the lecturer gives more marks for more than one (29 Oct 0:02). Names must contain `CK_PAYMENT` and `CK_MAINTENANCE_dates` (the tests look for them). `DROP CONSTRAINT IF EXISTS`, then `WITH CHECK ADD`.

### 2.2 Function (D12): `dbo.fn_OutstandingBalance(@reservation_id INT) RETURNS DECIMAL(10,2)`
- The formula above, each part `ISNULL(..., 0)` from its own subquery (bill, cancellation, no-show, payments, refunds), so a reservation with no bill or no payments still gives a number.
- Used by `usp_CheckOutAndBill` (OUTPUT value) and handy for query xxx. Why a function: one value, used inside SELECT/WHERE, one definition of "balance" for the whole system; a procedure cannot be used in a WHERE clause.

### 2.3 Stored procedure (W5): `usp_CheckOutAndBill`
- `@reservation_id INT, @checkout_at DATETIME2(0) = NULL` (NULL = `SYSDATETIME()`; tests pass a fixed time), `@balance DECIMAL(10,2) OUTPUT`; returns 0.
- Checks before any write: reservation exists; status is `Checked In` (else message contains **`not checked in`**, which also covers a second check-out); every stay has `actual_checkin`; no `BILL` row yet; `@checkout_at` is after each stay's `actual_checkin`.
- In one transaction:
  1. `UPDATE STAY SET actual_checkout = @checkout_at` where still NULL;
  2. `INSERT INTO BILL` with `room_charge` = SUM(`vw_StayNightCharge.night_total`) over the reservation's stays, `service_charge` = SUM(`RESERVATION_SERVICE.charge_amount`), `extra_charge` = SUM(`STAY_EXTRA.charge_amount`), `additional_charge` = SUM(`ADDITIONAL_CHARGE.amount`), `discount` = SUM(`RESERVATION_DISCOUNT.discount_amount`), `issued_at = @checkout_at` (same SQL shape as the BILL insert in `02_data.sql`);
  3. `UPDATE RESERVATION SET status = N'Checked Out'`;
  4. `SET @balance = dbo.fn_OutstandingBalance(@reservation_id)`.
- Tables: reads the charge tables and the view; writes `STAY`, `BILL`, `RESERVATION`.

### 2.4 Trigger (W6): `trg_Stay_BlockMaintenance` (AFTER INSERT, UPDATE on `STAY`)
- Acts only when `room_id`, `scheduled_checkin` or `scheduled_checkout` is set or changed (`IF UPDATE(...)`; M1's `trg_Stay_SyncHotel` also updates STAY).
- Rejects (rollback, then error with **`maintenance`** in the message, naming room, hotel and the job's dates) when an active stay (reservation not `Cancelled`/`NoShow`) in `inserted` has a room with a maintenance job overlapping its nights: `m.start_date < CAST(s.scheduled_checkout AS DATE) AND COALESCE(m.actual_end_date, m.expected_end_date) >= CAST(s.scheduled_checkin AS DATE)`.
- **No `GETDATE()` / `SYSDATETIME()` in the trigger.** The rule compares the job's own date range with the stay's own dates, so the result does not change with the day the demo is run. A job that overruns is handled by data, not by the clock: staff set `actual_end_date` when it finishes, or push `expected_end_date` out while it is still open (seed job 2: expected 15 Jan, actual 18 Jan, blocks to 18 Jan).
- **Agreement with M1.** M1's `fn_AvailableRooms(..., @as_of)` uses the same window, plus "open and `expected_end_date < @as_of` blocks with no end". With `@as_of = '2026-10-19'` (every M1/M5 query and the demo) no seed job is overdue, so both give identical answers. The two only differ if someone passes a later `@as_of` (for example `GETDATE()` in January) for a job still open past its expected end; do not do that in the demo, and say in the viva that the trigger deliberately has no clock (a trigger that changes its answer with the date makes tests and the demo unrepeatable).
- **Room 202 story (seed job 1, room_id 4, KL):** open from 10 Oct 2026, expected end 30 Oct 2026, no actual end. Stays on 10-30 Oct 2026 are rejected (trigger) and the room is not listed free (M1, `@as_of` 19 Oct). From 31 Oct 2026 both treat it as free. Needs base change (Lim): none; `02_data.sql` stays as it is.
- Multi-row safe; rollback before the error.
- Not covered (say so in the viva): adding a MAINTENANCE row over a room that already has bookings, and re-activating a cancelled reservation into a maintenance window (M1 notes the latter as M5's rule). Optional extension: a second trigger on MAINTENANCE.

### 2.5 Optimisation strategy (W10): horizontal partitioning of `PAYMENT` by year, simulated in `GSHG_OPT` (decided, P7)
- Decided (P7, Cai, 19 Dec): PAYMENT year tables, Lab 9 style, in `GSHG_OPT` only; the primary-key change happens there, never in base. Where: the separate optimisation database `GSHG_OPT` only (D13; lecture 29 Oct: "use a separate database to simulate"). The base `GSHG` `PAYMENT` is not touched. File `M5_Billing_Payments_Maintenance/M5_optimisation.sql`, starting `USE GSHG_OPT;`, shaped like `M1_optimisation.sql`: undo (rerun safety) -> BEFORE query -> apply -> AFTER query -> PASS checks. `M5_objects.sql` holds no optimisation DDL.
- **Technique = what the course teaches.** W10 slides 18-19 (`lectures/W10 Optimization Strategy.md:105-112`): "decompose them into a number of smaller and more manageable partitions", horizontal (subsets of rows, same columns) or vertical. Lab 9 (`lectures/labs/Lab_Exercise_9.md:1-3`, `:101-131`) does it with **separate tables**, each keeping the primary key, rows copied across with `INSERT ... SELECT`, then the same query re-run against the partition and compared with `SET STATISTICS IO/TIME ON` and the execution plan (`:80-99`, `:157-175`). Do the same, horizontally. Do **not** use `CREATE PARTITION FUNCTION/SCHEME` or re-key `PAYMENT`: none of that is in the lectures or labs, and a clustered index on `paid_at` is Lab 10 (`Lab_Exercise_10.md:94-96`), a different strategy that would mix its gain into yours.
- Apply step (all in `GSHG_OPT`):
  - Three tables with the same columns as `PAYMENT`, each `CONSTRAINT PK_PAYMENT_2024 PRIMARY KEY CLUSTERED (payment_id)` (Lab 9 `:111`, `:122`) and a `CHECK (paid_at >= '2024-01-01' AND paid_at < '2025-01-01')`: `PAYMENT_2024`, `PAYMENT_2025`, and `PAYMENT_2026_on` (paid_at from 2026-01-01; holds the base seed and the future). Keep the FK to `RESERVATION`.
  - Copy: `INSERT INTO PAYMENT_2025 (...) SELECT ... FROM PAYMENT WHERE paid_at >= '2025-01-01' AND paid_at < '2026-01-01'`, and likewise for the others (needs `SET IDENTITY_INSERT ... ON` to keep `payment_id`, or make the partition key a plain `INT`, not `IDENTITY`).
  - View `vw_PaymentAll` = the three tables joined with `UNION ALL`, for queries that span years (and for the application to keep one name). The CHECK constraints let SQL Server skip the tables a date filter cannot match.
  - The original `PAYMENT` stays in `GSHG_OPT` as the BEFORE baseline; say in the report that a live system would then retire it (rename or drop) and point the application at the view.
- Evidence (`results/optimisation_query_xxxiii.txt`, the output of `M5_optimisation.sql`): run query xxxiii for one 2025 month (`GSHG_OPT` has about 1,950 generated payments in 2024-2025) BEFORE on `PAYMENT` and AFTER on `PAYMENT_2025` (and once through `vw_PaymentAll` to show the table elimination in the plan), each with `SET STATISTICS IO ON; SET STATISTICS TIME ON;` as in Lab 9, plus the actual execution plan. Record logical reads (before: the whole table; after: one year's table) and the plan operators. Because `PAYMENT` and every partition are clustered on `payment_id` only, the saving is purely the smaller table: no index effect is mixed in. PASS checks: same rows before/after; the three tables' row counts add up to `PAYMENT`'s count and none overlaps a boundary.
- Trade-off to write up (W10 s20 disadvantages, 9 Dec lecture): gain = fewer pages read per period report and smaller, easier-to-maintain tables; loss = a query across years needs the view and `UNION ALL`, inserts must be routed to the right table (or the view needs an `INSTEAD OF` trigger), a new table each year, FKs and the primary key are per table, and updates that change `paid_at` across a boundary must move the row.
- Distinct from M1 (FK copy), M2 (precompute derived data) and M4 (combining 1:1).

## 3. Queries xxix-xxxv (`M5_queries.sql`)

Plain SELECT and JOIN (ROLLUP/CUBE in xxxiii); window functions allowed but not required (22 Oct 0:56); no procedure or trigger calls. Parameters `DECLARE`d at the top; "today" is `@as_of DATE = '2026-10-19'`; money columns labelled `(RM)`. Copy M1's block-comment layout.
**Every query must return rows on the base data** (01+02, no volume rows), or the lecturer assumes it is wrong (22 Oct 0:48). The expected results below are on base data; if a query returns nothing, ask Lim for a seed row.

| # | Question (brief) | Output shape | Tables | Hints | Expected (seed) |
|---|---|---|---|---|---|
| xxix | Room charges, service charges, discounts, payments and outstanding balance for one reservation | one row: room, services, extras, additional charges, discounts, cancellation/no-show charge, payments, refunds, balance (all RM) | BILL (or the detail tables before check-out), PAYMENT, CANCELLATION, NO_SHOW | Use the formula in section 1 in plain SQL (show the parts; the brief wants them listed). Include extras and additional charges even though the brief's list is shorter. For a reservation with no bill, take the parts from the detail tables or show 0 and say which | 1002: room 2340.00, services 525.00, extras 60.00, additional 0, discount 0, paid 2725.00, balance 200.00 |
| xxx | Checked-out reservations that still owe money | reservation_id, guest, hotel, bill total, paid, balance | RESERVATION, BILL, PAYMENT, GUEST, HOTEL | status `Checked Out` and balance > 0; aggregate payments in a derived table first so the bill is not multiplied by the number of payments (fan trap) | 1002 (200.00), 1017 (146.00) |
| xxxi | Rooms currently under maintenance: hotel, room number, start date, expected completion | hotel, room_no, start_date, expected_end_date, (days overdue) | MAINTENANCE, ROOM, HOTEL | "Currently" = `start_date <= @as_of` and `actual_end_date IS NULL` (an overdue job still counts); a planned future job does not | room 202 KL, 10 Oct 2026, expected 30 Oct 2026 |
| xxxii | Rooms with no completed stays in a date range | hotel, room_no, category | ROOM, STAY, RESERVATION | `NOT EXISTS` (or LEFT JOIN ... IS NULL); completed stay = reservation `Checked Out` with `actual_checkout` (GLOSSARY, P6); stay overlaps the range (half-open) | 2026-01-01..2026-06-30: 10 of 14 rooms |
| xxxiii | Payments received by hotel and method in a month, hotel subtotals, grand total. **ROLLUP or CUBE** | hotel, method, total (RM); subtotal rows labelled with `GROUPING()` | PAYMENT, RESERVATION, HOTEL | `pay_type = N'Payment'` only ("received"; say so), month as a half-open range on `paid_at` (sargable, lets partition elimination work); `GROUP BY ROLLUP (h.name, p.method)` | Oct 2026: Bangkok Cash 300.00, KL Credit Card 200.00, Penang Credit Card 561.00, Singapore Credit Card 500.00; grand total 1561.00 |
| xxxiv | Hotel with the highest revenue from completed stays in a quarter | hotel, revenue (RM) | BILL, RESERVATION, HOTEL | Revenue = bill total of reservations checked out in the quarter (`BILL.issued_at`); state the definition; `TOP (1) WITH TIES` | Q3 2026: Singapore 4707.00 (KL 961.00, Penang 374.00) |
| xxxv | Your own query on billing, payments or maintenance | your choice | | Default from design-review: room-nights lost to maintenance per hotel in a period with average job length; count distinct (room, day) so overlapping jobs are not double-counted (`gshg-sql-review` gotcha) | |

## 4. Tests (written first)

`M5_Billing_Payments_Maintenance/M5_tests.todo.sql` holds 15 acceptance tests in M1's format (tests 1-15; the partition check lives in `M5_optimisation.sql`). They fail now. The `.todo.sql` name keeps them out of `scripts/verify.sh` (which runs only `*_tests.sql`) so CI stays green; `git mv` the file over `M5_tests.sql` in your PR once the objects exist. Do not weaken a test; if the spec is wrong, ask Lim.

| Test | Object | Case |
|---|---|---|
| 1-4 | constraints | negative amount, unknown pay_type, expected end before start rejected; valid payment and refund accepted |
| 5 | fn_OutstandingBalance | six seed reservations (owing, settled, refunded, no-show, late cancel, deposit) |
| 6 | usp_CheckOutAndBill | 1009 with an added RM 40 additional charge and RM 55 discount: bill parts, status, actual check-out, balance 905.00 |
| 7 | usp_CheckOutAndBill | 1010 with nothing paid: balance 891.00 |
| 8, 9 | usp_CheckOutAndBill | not checked in, and already checked out: rejected (`not checked in`), no bill written |
| 10, 12 | trigger | planned maintenance blocks UPDATE and INSERT |
| 11 | trigger | room without maintenance accepted |
| 13 | trigger | an overrun job blocks to its actual end date |
| 14 | trigger | room 202's open job blocks a stay inside 10-30 Oct 2026 |
| 15 | trigger | the same room is accepted for a stay after the expected end (1-4 Mar 2027): the trigger has no clock and no open-ended block |

The optimisation check (PAYMENT split into year tables) is in `M5_optimisation.sql` and runs in `GSHG_OPT`, not in the tests file.

## 5. Viva questions you should be able to answer
1. Write the outstanding-balance formula. Why are refunds added, and what does a negative balance mean?
2. Why does BILL store totals that could be calculated? (Snapshot at check-out; W10 derived data.) What happens if a service is added after the bill?
3. Why `amount > 0` plus `pay_type`, instead of negative amounts for refunds?
4. Walk through `usp_CheckOutAndBill` for 1009: which tables, in which order, inside one transaction; what if the BILL insert fails?
5. Why is the maintenance rule a trigger and not a CHECK? Why does it ignore cancelled stays?
6. Why does the trigger not use today's date? How does it treat a job that is still open after its expected end, and how does that compare with M1's `fn_AvailableRooms` and its `@as_of`?
7. Why `fn_OutstandingBalance` as a function and not a procedure?
8. In xxx, what goes wrong if you join BILL and PAYMENT directly and SUM?
9. Why split `PAYMENT` into year tables (Lab 9 style, horizontal)? What do your logical reads show before and after, and what do you lose (cross-year queries, routing inserts)?
10. In xxxiii, what are the ROLLUP NULL rows and how do you label them?
11. Why is the partitioning in `GSHG_OPT` and not in the demo database? What would it cost to apply it to `GSHG` (keys, FKs, queries, the view)?

### Live-modify drills (the lecturer may ask you to change code in the demo; 22 Oct 0:18, 24 Nov 1:13)
Rehearse each on your own laptop with the full script set loaded; know the exact line and rerun the relevant test.
1. "Do not count refunds in the balance": edit `fn_OutstandingBalance`; rerun test 5 and say which seed balances change.
2. "Allow check-out of a reservation that is only Confirmed": edit the procedure's status check; explain why that is wrong.
3. "Let a finished maintenance job stop blocking one day earlier": change `>=` to `>` on the end date in the trigger; rerun tests 13-14 and say which of them change.
4. "Show CUBE instead of ROLLUP in xxxiii" or "only Credit Card": edit the GROUP BY or WHERE and explain the new rows.
5. "Add a partition for 2027" (in `GSHG_OPT`): create `PAYMENT_2027` with its CHECK, narrow the `PAYMENT_2026_on` CHECK, add it to `vw_PaymentAll`; rerun the PASS checks.

## 6. Definition of done
- [ ] `M5_objects.sql`: both CHECK constraints, fn_OutstandingBalance, usp_CheckOutAndBill, trg_Stay_BlockMaintenance (no `GETDATE()`); rerunnable; header comments; no optimisation DDL (base `PAYMENT` unchanged).
- [ ] `M5_optimisation.sql` (`USE GSHG_OPT`): PAYMENT split into year tables plus `vw_PaymentAll`, before/after query xxxiii with STATISTICS IO/TIME and plan, PASS checks; verify runs it.
- [ ] `M5_tests.todo.sql` renamed to `M5_tests.sql`; every test PASS; `scripts/verify.sh` (or `.ps1`) prints `VERIFY OK` locally and in CI.
- [ ] Optimisation evidence saved in `M5_Billing_Payments_Maintenance/results/`.
- [ ] Queries xxix-xxxv run on base data and **each returns rows**; results saved; none calls a procedure or trigger.
- [ ] `gshg-sql-review` pass with no Blocking findings.
- [ ] Report sections, labelled with your name, written in `report/`: `2.5.5-M5-optimisation-strategy.md`, `2.6.5-M5-design.md`, `3.3.5-M5-optimisation.md`, `3.4.5-M5-constraints-triggers.md`, `3.5.5-M5-tsql-features.md`, `3.6.5-M5-queries.md`, `reflections/M5-reflection.md`. Design sections have no SQL; implementation sections show the code, test data before/after and each query with its result grid.
- [ ] Every query and test shown in the report is wrapped in `-- region: <item>` and `-- endregion: <item>` comment lines (queries `q29` to `q35` for xxix-xxxv, tests `t1` to `t15`, and the optimisation run), so `scripts/capture-results.sh` can screenshot it.
- [ ] Assumptions/limitations in the report, one line: why the extra function `fn_OutstandingBalance` exists (D12). (M5 adds no status or category beyond the brief.)
- [ ] Viva sheet `M5_Billing_Payments_Maintenance/M5_viva.md` with the live-modify drills, rehearsed once aloud on your own laptop.
- [ ] Fallback: no commit by 29 Dec -> Lim drafts from this spec (D2).

## 7. Open points for Lim
- Settled (P6): "completed stay" and "blocked room" are in `GLOSSARY.md` (xxxii, xxxiv; M2 viii uses the first too). The outstanding-balance formula is in the glossary too.
- Settled (P7, D13): the partitioning happens only in `GSHG_OPT`; the base table is not touched. Technique: Lab 9 style year tables plus a `UNION ALL` view, because partition functions and schemes are not taught.
- Needs base change (Lim): none. Room 202 stays as seeded (10-30 Oct 2026, open); the demo must pass `@as_of = '2026-10-19'` to `fn_AvailableRooms`, never `GETDATE()`.
