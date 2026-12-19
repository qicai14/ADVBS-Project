# M2 Guests and room occupancy: constraint, procedure, function, trigger, optimisation, queries viii-xiv

Owner slot: M2  (Brosnan)
Blocked by: none (needs `lim/design-v2` and `lim/harness` merged to `main` first: PRs #9, #10)
Touches: `M2_Guests_Occupancy/M2_objects.sql`, `M2_Guests_Occupancy/M2_optimisation.sql`, `M2_Guests_Occupancy/M2_tests.sql` (from `M2_tests.todo.sql`), `M2_Guests_Occupancy/M2_queries.sql`, `M2_Guests_Occupancy/results/`, `M2_Guests_Occupancy/M2_viva.md`

## What
Brief: "Each room has a maximum occupancy, and every person staying in a room must be recorded. At least one adult aged 18 or above must be assigned to each occupied room." Build `CK_GUEST_dob` and `CK_GUEST_email` (two constraints), `fn_AgeCategory`, `usp_AddOccupant` and `trg_StayOccupant_Rules` in the base `GSHG`; simulate the `STAY_OCCUPANT.age_category` denormalisation (W10 "precompute derived data", slide 20, Table 18.1) in the separate database `GSHG_OPT` (D13); then queries viii-xiv (7 of the group's 28), each returning rows on the base data. Full spec: `docs/plans/tickets/M2-spec.md`.

## Acceptance tests
Each is a numbered block in `M2_tests.sql` (start from `M2_tests.todo.sql`) that prints `PASS n` or `FAIL n`; `scripts/verify.sh` must exit 0.
- [ ] T1-T2 `CK_GUEST_dob`: dob tomorrow -> error contains "CK_GUEST_dob"; dob 1990-01-01 -> accepted
- [ ] T3 `fn_AgeCategory`: (2014-06-01, 2026-01-10) -> Child; (2024-11-20, 2026-01-10) -> Infant; (2008-10-17, 2026-10-17) -> Adult; (2010-08-15, 2026-03-05) -> Teen
- [ ] T4 `CK_GUEST_email`: email 'not-an-email' -> error contains "CK_GUEST_email"
- [ ] T5 `usp_AddOccupant` stay 5024, guest 26 -> return 0, OUTPUT 'Child', row saved
- [ ] T6 `usp_AddOccupant` stay 5012 (cancelled) -> error contains "not active", nothing saved
- [ ] T7, T11 occupant over `max_occupancy` (single row 5001+guest 6; two rows into 5024) -> error contains "maximum occupancy", nothing saved
- [ ] T8, T9, T13 room left with no adult (remove guest 3 from 5002; remove guest 8 from 5004; child first into empty stay) -> error contains "adult"
- [ ] T10 remove guest 15 from 5010 (guest 16 is 18 that day) -> accepted
- [ ] T12 NULL email (a child) accepted; direct INSERT (5024, 27) next to an adult accepted
- [ ] `M2_optimisation.sql` in `GSHG_OPT`: PASS same rows before/after; `age_category` backfilled (5002/4 Child, 5002/5 Infant, 5004/9 Teen, 5010/16 Adult), no NULLs

## Done when
- [ ] Acceptance tests pass in CI.
- [ ] `gshg-sql-review` pass with no blocking findings.
- [ ] Optimisation before/after evidence from `GSHG_OPT` (volume data) saved in `results/`; base `GSHG` unchanged.
- [ ] Queries viii-xiv run on base data, every one returns rows, results saved; plain SELECT/JOIN only.
- [ ] Report sections written in `report/` (`2.5.2-M2-optimisation-strategy.md`, `2.6.2-M2-design.md`, `3.3.2-M2-optimisation.md`, `3.4.2-M2-constraints-triggers.md`, `3.5.2-M2-tsql-features.md`, `3.6.2-M2-queries.md`, `reflections/M2-reflection.md`); each query and test shown is wrapped in `-- region: q8` ... `-- endregion: q8` comment lines (q8-q14, t1-t13) for `scripts/capture-results.sh`; one line each in assumptions for `Teen` (brief names only adult, child, infant) and the extra function (D12); viva sheet written with the live-modify drills (spec section 5), rehearsed on your own laptop.
- [ ] First commit by 29 Dec (D2 fallback), done by 2 Jan.

## Notes
Lecture: W5 (procedure), W6 (trigger), W10 s20, Table 18.1 (precompute derived data), W1/W2 (age bands are derived, not a subtype). Decisions: D2, D6, D12, D13. Glossary terms used: age band, active stay, completed stay, overlap, as-of date.
