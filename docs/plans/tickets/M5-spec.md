# M5 spec: Billing, payments and maintenance

Owner slot: **M5 Shawn**. Folder: `M5_Billing_Payments_Maintenance/`. Drafted 18 Dec 2026 for Lim to review; posted as an issue from `M5-issue.md` (D10).
Read first: `AGENTS.md`, `GLOSSARY.md` (blocked room, money, as-of date), `design/erd.md` section 6 (assumption 8: outstanding balance), `docs/sql-conventions.md`, the `member-slot` skill, and `M1_Reservations_Availability/` as the worked example (M1's `fn_AvailableRooms` already uses the maintenance rule).

Dates: first commit by **29 Dec** (D2 fallback cut-off). Slot done by **2 Jan** (D1; hand-in may be 3 Jan, see D1 DISPUTED).
Your 7 queries are part of the group's **28** (4 members x 7; M3 dropped).

## 1. Scope from the brief

> "At check-out, the final bill includes room charges, optional services, applicable discounts, and any additional charges. Payments and refunds must be recorded so that the outstanding balance can be determined. Rooms taken out of service for maintenance cannot be assigned to reservations during the maintenance period."

Tables: `BILL` (snapshot at check-out), `PAYMENT` (`pay_type` Payment or Refund), `MAINTENANCE`, `STAY`, `RESERVATION`, `RESERVATION_SERVICE`, `STAY_EXTRA`, `ADDITIONAL_CHARGE`, `RESERVATION_DISCOUNT`, `CANCELLATION`, `NO_SHOW`, view `vw_StayNightCharge` (room charge with child supplements).

**Outstanding balance** (one formula for M5 and the report, `design/erd.md` assumption 8):

    balance = bill total + cancellation charge + no-show charge - payments + refunds
    bill total = room_charge + service_charge + extra_charge + additional_charge - discount   (0 before check-out)

Additional charges and discounts must be in it. A negative balance is a deposit held. Seed checks: 1002 owes 200.00, 1017 owes 146.00, 1019 holds a 200.00 deposit (-200.00).

**Blocked room** (GLOSSARY, same as M1): a maintenance job blocks its room from `start_date` to `actual_end_date` if finished, else `expected_end_date`; an open job whose `expected_end_date` has passed blocks the room with no end.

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
- Rejects (rollback, then error with **`maintenance`** in the message, naming room, hotel and the job's dates) when an active stay (reservation not `Cancelled`/`NoShow`) in `inserted` has a room with a maintenance job overlapping its nights: `m.start_date < CAST(s.scheduled_checkout AS DATE) AND effective_end >= CAST(s.scheduled_checkin AS DATE)`, where `effective_end = COALESCE(actual_end_date, CASE WHEN expected_end_date < CAST(GETDATE() AS DATE) THEN '9999-12-31' ELSE expected_end_date END)` (same rule as M1's `fn_AvailableRooms`, with today instead of `@as_of` because a trigger guards live data).
- Multi-row safe; rollback before the error.
- Not covered (say so in the viva): adding a MAINTENANCE row over a room that already has bookings, and re-activating a cancelled reservation into a maintenance window (M1 notes the latter as M5's rule). Optional extension: a second trigger on MAINTENANCE.

### 2.5 Optimisation strategy (W10): horizontal partitioning of `PAYMENT` by year, simulated in `GSHG_OPT`
- Where: the separate optimisation database `GSHG_OPT` only (D13; lecture 29 Oct: "use a separate database to simulate"). **Do not re-key `PAYMENT` in the base `GSHG`**: base `PAYMENT` keeps its clustered `PK_PAYMENT`. File `M5_Billing_Payments_Maintenance/M5_optimisation.sql`, starting `USE GSHG_OPT;`, shaped like `M1_optimisation.sql`: undo (rerun safety) -> BEFORE query -> apply -> AFTER query -> PASS checks. `M5_objects.sql` holds no optimisation DDL.
- W10 s18-19: split a relation's rows into partitions. Payment reports (query xxxiii, monthly; xxxiv, quarterly) touch one period, so SQL Server reads only that year's partition (partition elimination).
- Apply step (SQL Server Standard, Express and Developer support partitioning since 2016 SP1):
  - `CREATE PARTITION FUNCTION pf_PaymentYear (DATETIME2(0)) AS RANGE RIGHT FOR VALUES ('2025-01-01', '2026-01-01', '2027-01-01');`
  - `CREATE PARTITION SCHEME ps_PaymentYear AS PARTITION pf_PaymentYear ALL TO ([PRIMARY]);`
  - Re-key `PAYMENT` in `GSHG_OPT`: drop `PK_PAYMENT` (clustered), re-add it `PRIMARY KEY NONCLUSTERED (payment_id)`, then `CREATE CLUSTERED INDEX CX_PAYMENT_paid_at ON PAYMENT (paid_at) ON ps_PaymentYear (paid_at);`. The undo step reverses this so the file reruns.
  - Lab 9 shows vertical partitioning with separate tables; the report should name horizontal partitioning, show the four year ranges, and note the manual alternative (one table per year plus a `UNION ALL` view).
- Evidence (`results/optimisation_query_xxxiii.txt`, the output of `M5_optimisation.sql`): run query xxxiii for a 2025 month (`GSHG_OPT` has about 1,950 generated payments in 2024-2025) before and after, with `SET STATISTICS IO, TIME ON` and the actual execution plan; record logical reads and the plan's "Actual Partition Count" (1 after). Be ready to say how much of the gain comes from clustering on `paid_at` and how much from partition elimination. PASS checks: same rows before/after; `PAYMENT` has at least 3 partitions (moved here from the base tests).
- Trade-off to write up (9 Dec lecture): gain = fewer pages read per period report; loss = a non-clustered PK (lookups by `payment_id` cost one more step), boundaries to maintain each year.
- Distinct from M1 (FK copy), M2 (non-key copy) and M4 (combining 1:1).

## 3. Queries xxix-xxxv (`M5_queries.sql`)

Plain SELECT and JOIN (ROLLUP/CUBE in xxxiii); window functions allowed but not required (22 Oct 0:56); no procedure or trigger calls. Parameters `DECLARE`d at the top; "today" is `@as_of DATE = '2026-10-19'`; money columns labelled `(RM)`. Copy M1's block-comment layout.
**Every query must return rows on the base data** (01+02, no volume rows), or the lecturer assumes it is wrong (22 Oct 0:48). The expected results below are on base data; if a query returns nothing, ask Lim for a seed row.

| # | Question (brief) | Output shape | Tables | Hints | Expected (seed) |
|---|---|---|---|---|---|
| xxix | Room charges, service charges, discounts, payments and outstanding balance for one reservation | one row: room, services, extras, additional charges, discounts, cancellation/no-show charge, payments, refunds, balance (all RM) | BILL (or the detail tables before check-out), PAYMENT, CANCELLATION, NO_SHOW | Use the formula in section 1 in plain SQL (show the parts; the brief wants them listed). Include extras and additional charges even though the brief's list is shorter. For a reservation with no bill, take the parts from the detail tables or show 0 and say which | 1002: room 2340.00, services 525.00, extras 60.00, additional 0, discount 0, paid 2725.00, balance 200.00 |
| xxx | Checked-out reservations that still owe money | reservation_id, guest, hotel, bill total, paid, balance | RESERVATION, BILL, PAYMENT, GUEST, HOTEL | status `Checked Out` and balance > 0; aggregate payments in a derived table first so the bill is not multiplied by the number of payments (fan trap) | 1002 (200.00), 1017 (146.00) |
| xxxi | Rooms currently under maintenance: hotel, room number, start date, expected completion | hotel, room_no, start_date, expected_end_date, (days overdue) | MAINTENANCE, ROOM, HOTEL | "Currently" = `start_date <= @as_of` and `actual_end_date IS NULL` (an overdue job still counts); a planned future job does not | room 202 KL, 10 Oct 2026, expected 30 Oct 2026 |
| xxxii | Rooms with no completed stays in a date range | hotel, room_no, category | ROOM, STAY, RESERVATION | `NOT EXISTS` (or LEFT JOIN ... IS NULL); completed stay = reservation `Checked Out` with `actual_checkout` (GLOSSARY proposal, Lim to confirm); stay overlaps the range (half-open) | 2026-01-01..2026-06-30: 10 of 14 rooms |
| xxxiii | Payments received by hotel and method in a month, hotel subtotals, grand total. **ROLLUP or CUBE** | hotel, method, total (RM); subtotal rows labelled with `GROUPING()` | PAYMENT, RESERVATION, HOTEL | `pay_type = N'Payment'` only ("received"; say so), month as a half-open range on `paid_at` (sargable, lets partition elimination work); `GROUP BY ROLLUP (h.name, p.method)` | Oct 2026: Bangkok Cash 300.00, KL Credit Card 200.00, Penang Credit Card 561.00, Singapore Credit Card 500.00; grand total 1561.00 |
| xxxiv | Hotel with the highest revenue from completed stays in a quarter | hotel, revenue (RM) | BILL, RESERVATION, HOTEL | Revenue = bill total of reservations checked out in the quarter (`BILL.issued_at`); state the definition; `TOP (1) WITH TIES` | Q3 2026: Singapore 4707.00 (KL 961.00, Penang 374.00) |
| xxxv | Your own query on billing, payments or maintenance | your choice | | Default from design-review: room-nights lost to maintenance per hotel in a period with average job length; count distinct (room, day) so overlapping jobs are not double-counted (`gshg-sql-review` gotcha) | |

## 4. Tests (written first)

`M5_Billing_Payments_Maintenance/M5_tests.todo.sql` holds 15 acceptance tests in M1's format. They fail now. The `.todo.sql` name keeps them out of `scripts/verify.sh` (which runs only `*_tests.sql`) so CI stays green; `git mv` the file over `M5_tests.sql` in your PR once the objects exist. Do not weaken a test; if the spec is wrong, ask Lim.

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
| 14 | trigger | an overdue open job blocks with no end |

The optimisation check (PAYMENT partitioned, former test 15) is in `M5_optimisation.sql` and runs in `GSHG_OPT`, not in the tests file.

## 5. Viva questions you should be able to answer
1. Write the outstanding-balance formula. Why are refunds added, and what does a negative balance mean?
2. Why does BILL store totals that could be calculated? (Snapshot at check-out; W10 derived data.) What happens if a service is added after the bill?
3. Why `amount > 0` plus `pay_type`, instead of negative amounts for refunds?
4. Walk through `usp_CheckOutAndBill` for 1009: which tables, in which order, inside one transaction; what if the BILL insert fails?
5. Why is the maintenance rule a trigger and not a CHECK? Why does it ignore cancelled stays?
6. How does the trigger decide that an open job whose expected end has passed still blocks the room?
7. Why `fn_OutstandingBalance` as a function and not a procedure?
8. In xxx, what goes wrong if you join BILL and PAYMENT directly and SUM?
9. What does partition elimination mean, and how does your evidence show it? Which part of the gain is the clustered index?
10. In xxxiii, what are the ROLLUP NULL rows and how do you label them?
11. Why is the partitioning in `GSHG_OPT` and not in the demo database? What would it cost to apply it to `GSHG`?

### Live-modify drills (the lecturer may ask you to change code in the demo; 22 Oct 0:18, 24 Nov 1:13)
Rehearse each on your own laptop with the full script set loaded; know the exact line and rerun the relevant test.
1. "Do not count refunds in the balance": edit `fn_OutstandingBalance`; rerun test 5 and say which seed balances change.
2. "Allow check-out of a reservation that is only Confirmed": edit the procedure's status check; explain why that is wrong.
3. "Let a finished maintenance job stop blocking one day earlier": change `>=` to `>` on the end date in the trigger; rerun tests 13-14.
4. "Show CUBE instead of ROLLUP in xxxiii" or "only Credit Card": edit the GROUP BY or WHERE and explain the new rows.
5. "Add a partition boundary for 2028" (in `GSHG_OPT`): `ALTER PARTITION FUNCTION ... SPLIT RANGE ('2028-01-01')` after `ALTER PARTITION SCHEME ... NEXT USED`.

## 6. Definition of done
- [ ] `M5_objects.sql`: both CHECK constraints, fn_OutstandingBalance, usp_CheckOutAndBill, trg_Stay_BlockMaintenance; rerunnable; header comments; no optimisation DDL (base `PAYMENT` unchanged).
- [ ] `M5_optimisation.sql` (`USE GSHG_OPT`): PAYMENT partitioning, before/after query xxxiii, PASS checks; verify runs it.
- [ ] `M5_tests.todo.sql` renamed to `M5_tests.sql`; every test PASS; `scripts/verify.sh` (or `.ps1`) prints `VERIFY OK` locally and in CI.
- [ ] Optimisation evidence saved in `M5_Billing_Payments_Maintenance/results/`.
- [ ] Queries xxix-xxxv run on base data and **each returns rows**; results saved; none calls a procedure or trigger.
- [ ] `gshg-sql-review` pass with no Blocking findings.
- [ ] Report sections (design without SQL; implementation with code as SSMS screenshots, test data before/after, each query with its result grid), labelled with your name.
- [ ] Viva sheet `M5_Billing_Payments_Maintenance/M5_viva.md` with the live-modify drills, rehearsed once aloud on your own laptop.
- [ ] Fallback: no commit by 29 Dec -> Lim drafts from this spec (D2).

## 7. Open points for Lim
- Confirm "completed stay" in `GLOSSARY.md` (xxxii, xxxiv; M2 viii uses it too).
- Move the outstanding-balance formula from `design/erd.md` assumption 8 into `GLOSSARY.md` (the glossary entry is still TODO).
- Resolved by D13: the partitioning re-keys `PAYMENT` only in `GSHG_OPT`; the base table is not touched.
