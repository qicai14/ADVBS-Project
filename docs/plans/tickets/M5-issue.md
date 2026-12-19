# M5 Billing, payments and maintenance: constraints, procedure, function, trigger, partitioning, queries xxix-xxxv

Owner slot: M5  (Shawn)
Blocked by: none (needs `lim/design-v2` and `lim/harness` merged to `main` first: PRs #9, #10)
Touches: `M5_Billing_Payments_Maintenance/M5_objects.sql`, `M5_Billing_Payments_Maintenance/M5_optimisation.sql`, `M5_Billing_Payments_Maintenance/M5_tests.sql` (from `M5_tests.todo.sql`), `M5_Billing_Payments_Maintenance/M5_queries.sql`, `M5_Billing_Payments_Maintenance/results/`, `M5_Billing_Payments_Maintenance/M5_viva.md`

## What
Brief: "At check-out, the final bill includes room charges, optional services, applicable discounts, and any additional charges. Payments and refunds must be recorded so that the outstanding balance can be determined. Rooms taken out of service for maintenance cannot be assigned to reservations during the maintenance period." Build `CK_PAYMENT_amount_type` and `CK_MAINTENANCE_dates`, `fn_OutstandingBalance`, `usp_CheckOutAndBill`, `trg_Stay_BlockMaintenance`, then simulate yearly horizontal partitioning of PAYMENT (decided, P7) in the Lab 9 style (year tables plus a UNION ALL view, W10 s18-19) in the separate database `GSHG_OPT` only (D13; base PAYMENT and its primary key are not touched), and write queries xxix-xxxv (7 of the group's 28), each returning rows on the base data. Full spec: `docs/plans/tickets/M5-spec.md`.

## Acceptance tests
Each is a numbered block in `M5_tests.sql` (start from `M5_tests.todo.sql`) that prints `PASS n` or `FAIL n`; `scripts/verify.sh` must exit 0.
- [ ] T1-T3 negative amount / pay_type 'Chargeback' / expected end before start -> error names the CK_ constraint
- [ ] T4 payment 50.00 and refund 20.00 -> accepted
- [ ] T5 `fn_OutstandingBalance`: 1002 = 200.00, 1017 = 146.00, 1003 = 0, 1016 = 0, 1011 = 0, 1019 = -200.00
- [ ] T6 `usp_CheckOutAndBill` 1009 (+40.00 additional charge, +55.00 discount) -> BILL 1100 / 120 / 0 / 40 / 55, status Checked Out, actual_checkout set, OUTPUT 905.00
- [ ] T7 `usp_CheckOutAndBill` 1010 -> 891.00
- [ ] T8-T9 check out 1019 (Confirmed) or 1001 (already Checked Out) -> error contains "not checked in", no bill written
- [ ] T10, T12 room 6 during planned maintenance 1-20 Feb 2027 (UPDATE and INSERT) -> error contains "maintenance"
- [ ] T11 stay 5023 to room 2 -> accepted
- [ ] T13 room 9 on 16-17 Jan 2026 (job overran to 18 Jan) -> rejected
- [ ] T14 room 4 (room 202, open job 10-30 Oct 2026) on 20-22 Oct 2026 -> rejected
- [ ] T15 room 4 on 1-4 Mar 2027 (after the expected end; the trigger has no clock) -> accepted, agreeing with M1 `fn_AvailableRooms` at `@as_of` 2026-10-19
- [ ] `M5_optimisation.sql` in `GSHG_OPT`: PASS same rows before/after; year tables add up to PAYMENT's row count

## Done when
- [ ] Acceptance tests pass in CI.
- [ ] `gshg-sql-review` pass with no blocking findings.
- [ ] Partitioning before/after evidence from `GSHG_OPT` (reads, plan, partition count) saved in `results/`; base `GSHG` unchanged.
- [ ] Queries xxix-xxxv run on base data, every one returns rows, results saved; plain SELECT/JOIN only.
- [ ] Report sections written in `report/` (`2.5.5-M5-optimisation-strategy.md`, `2.6.5-M5-design.md`, `3.3.5-M5-optimisation.md`, `3.4.5-M5-constraints-triggers.md`, `3.5.5-M5-tsql-features.md`, `3.6.5-M5-queries.md`, `reflections/M5-reflection.md`); each query and test shown is wrapped in `-- region: q29` ... `-- endregion: q29` comment lines (q29-q35, t1-t15) for `scripts/capture-results.sh`; one line in assumptions for the extra function (D12); viva sheet written with the live-modify drills (spec section 5), rehearsed on your own laptop.
- [ ] First commit by 29 Dec (D2 fallback), done by 2 Jan.

## Notes
Lecture: W5, W6, W10 s18-19 (partitioning), Lab 9 (horizontal/vertical partition tables, STATISTICS IO/TIME evidence). Decisions: D2, D12, D13. Glossary terms used: blocked room, outstanding balance, completed stay, money, as-of date.
