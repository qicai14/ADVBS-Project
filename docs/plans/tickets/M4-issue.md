# M4 Changes, cancellations and no-shows: constraints, procedures, function, trigger, optimisation, queries xxii-xxviii

Owner slot: M4  (Melvin)
Blocked by: none (needs `lim/design-v2` and `lim/harness` merged to `main` first: PRs #9, #10)
Touches: `M4_Changes_Cancellations_NoShows/M4_objects.sql`, `M4_Changes_Cancellations_NoShows/M4_optimisation.sql`, `M4_Changes_Cancellations_NoShows/M4_tests.sql` (from `M4_tests.todo.sql`), `M4_Changes_Cancellations_NoShows/M4_queries.sql`, `M4_Changes_Cancellations_NoShows/results/`, `M4_Changes_Cancellations_NoShows/M4_viva.md`

## What
Brief: "A cancellation made less than 48 hours before the scheduled check-in time incurs a charge equal to the first night's room rate" and "Guests may change their stay dates or room category, subject to availability and any price difference." Build `CK_RESERVATION_status` and `CK_RESERVATION_CHANGE_real` (two constraints), `fn_CancellationCharge`, `usp_CancelReservation` (status first, then the CANCELLATION subtype row, D6), `usp_RecordNoShow` (required: status `NoShow` first, then the NO_SHOW row; charge from the rate plan after the check-in deadline) and `trg_Stay_LogChange` (logs to RESERVATION_CHANGE and re-prices STAY_NIGHT), then simulate the W10 strategy decided in P5 (combine the 1:1 CANCELLATION and NO_SHOW into RESERVATION) in the separate database `GSHG_OPT` only (D13), and write queries xxii-xxviii (7 of the group's 28), each returning rows on the base data. Full spec: `docs/plans/tickets/M4-spec.md`.

## Acceptance tests
Each is a numbered block in `M4_tests.sql` (start from `M4_tests.todo.sql`, which has T1-T15; you add T16-T17, 17 in all) that prints `PASS n` or `FAIL n`; `scripts/verify.sh` must exit 0.
- [ ] T1-T2 `CK_RESERVATION_status`: 'Unknown' -> error contains "CK_RESERVATION_status"; Pending -> Confirmed accepted
- [ ] T3 `fn_CancellationCharge(1019, ...)`: 2027-02-09 20:00 -> 418.00; 2027-02-08 14:00 (exactly 48 h) -> 0.00; 2027-01-05 -> 0.00
- [ ] T4 `usp_CancelReservation` 1019 at 2027-02-09 20:00 -> OUTPUT 418.00, status Cancelled, CANCELLATION row 418.00
- [ ] T5 `usp_CancelReservation` 1020 at 2027-01-05 10:00 -> 0.00
- [ ] T6-T7 cancel 1001 (Checked Out) or 1019 after check-in time -> error contains "cannot be cancelled", nothing changed
- [ ] T8 stay 5022 checkout +1 day -> RESERVATION_CHANGE row, price_difference 572.00, 4 nights
- [ ] T9 stay 5022 Family -> Suite -> price_difference 1254.00, nights total 2970.00
- [ ] T10 update of `accessible_requested` only -> no change row
- [ ] T11 change stay 5001 (Checked Out) -> error contains "cannot be changed"
- [ ] T12 move stay 5022 to Jan 2028 -> error contains "no rate"
- [ ] T13 one UPDATE of 5022 and 5023 -> two change rows (572.00 and 275.00)
- [ ] T14 `CK_RESERVATION_CHANGE_real`: change row with nothing changed -> error contains "CK_RESERVATION_CHANGE"
- [ ] T15 `CK_RESERVATION_CHANGE_real` trusted (`WITH CHECK`) over the seed changes
- [ ] T16 `usp_RecordNoShow` (you add it to the tests file): Confirmed reservation after the hotel's check-in deadline -> status `NoShow`, NO_SHOW row, charge = `noshow_charge_pct` of the booked nights, OUTPUT matches
- [ ] T17 `usp_RecordNoShow`: before the deadline, or a Checked Out reservation -> error contains "deadline" / "cannot be a no-show", nothing changed
- [ ] `M4_optimisation.sql` in `GSHG_OPT`: PASS same rows before/after; outcome columns filled exactly for Cancelled/NoShow

## Done when
- [ ] Acceptance tests pass in CI.
- [ ] `gshg-sql-review` pass with no blocking findings.
- [ ] Optimisation before/after evidence from `GSHG_OPT` saved in `results/`; base `GSHG` keeps the EER subtypes.
- [ ] Queries xxii-xxviii run on base data, every one returns rows, results saved; plain SELECT/JOIN only; xxvii states its rate formula.
- [ ] Report sections written in `report/` (`2.5.4-M4-optimisation-strategy.md`, `2.6.4-M4-design.md`, `3.3.4-M4-optimisation.md`, `3.4.4-M4-constraints-triggers.md`, `3.5.4-M4-tsql-features.md`, `3.6.4-M4-queries.md`, `reflections/M4-reflection.md`); each query and test shown is wrapped in `-- region: q22` ... `-- endregion: q22` comment lines (q22-q28, t1-t17) for `scripts/capture-results.sh`; one line each in assumptions for status `NoShow` (D6: a no-show is not a cancellation) and the extra function (D12); viva sheet written with the live-modify drills (spec section 6), rehearsed on your own laptop.
- [ ] First commit by 29 Dec (D2 fallback), done by 2 Jan.

## Notes
Lecture: W2 s17-29 (EER subtypes), W5, W6 (audit trigger, `labs/lab7.sql`), W10. Decisions: D2, D6, D12, D13, P5 (optimisation, spec section 3). Glossary terms used: cancellation, no-show, cancellation rate, active stay.
