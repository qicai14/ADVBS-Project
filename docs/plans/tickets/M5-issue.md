# M5 Billing, payments and maintenance: constraints, procedure, function, trigger, partitioning, queries xxix-xxxv

Owner slot: M5  (Shawn)
Blocked by: none (needs `lim/design-v2` and `lim/harness` merged to `main` first: PRs #9, #10)
Touches: `M5_Billing_Payments_Maintenance/M5_objects.sql`, `M5_Billing_Payments_Maintenance/M5_tests.sql` (from `M5_tests.todo.sql`), `M5_Billing_Payments_Maintenance/M5_queries.sql`, `M5_Billing_Payments_Maintenance/results/`, `M5_Billing_Payments_Maintenance/M5_viva.md`

## What
Brief: "At check-out, the final bill includes room charges, optional services, applicable discounts, and any additional charges. Payments and refunds must be recorded so that the outstanding balance can be determined. Rooms taken out of service for maintenance cannot be assigned to reservations during the maintenance period." Build `CK_PAYMENT_amount_type` and `CK_MAINTENANCE_dates`, `fn_OutstandingBalance`, `usp_CheckOutAndBill`, `trg_Stay_BlockMaintenance`, yearly horizontal partitioning of PAYMENT (W10), then queries xxix-xxxv. Full spec: `docs/plans/tickets/M5-spec.md`.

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
- [ ] T14 room 4 (open job, expected end passed) in Mar 2027 -> rejected
- [ ] T15 PAYMENT has at least 3 partitions

## Done when
- [ ] Acceptance tests pass in CI.
- [ ] `gshg-sql-review` pass with no blocking findings.
- [ ] Partitioning before/after evidence (reads, plan, partition count) saved in `results/`.
- [ ] Queries xxix-xxxv run with results saved; plain SQL only.
- [ ] Report section drafted (`report-section` skill) and viva sheet written.
- [ ] First commit by 29 Dec (D2 fallback), done by 2 Jan.

## Notes
Lecture: W5, W6, W10 s18-19 (partitioning), Lab 9-10 (STATISTICS IO evidence). Decisions: D2, D11, D12. Glossary terms used: blocked room, outstanding balance, completed stay, money, as-of date.
