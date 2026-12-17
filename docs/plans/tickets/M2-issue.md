# M2 Guests and room occupancy: constraint, procedure, function, trigger, optimisation, queries viii-xiv

Owner slot: M2  (Brosnan)
Blocked by: none (needs `lim/design-v2` and `lim/harness` merged to `main` first: PRs #9, #10)
Touches: `M2_Guests_Occupancy/M2_objects.sql`, `M2_Guests_Occupancy/M2_tests.sql` (from `M2_tests.todo.sql`), `M2_Guests_Occupancy/M2_queries.sql`, `M2_Guests_Occupancy/results/`, `M2_Guests_Occupancy/M2_viva.md`

## What
Brief: "Each room has a maximum occupancy, and every person staying in a room must be recorded. At least one adult aged 18 or above must be assigned to each occupied room." Build `CK_GUEST_dob`, `fn_AgeCategory`, the `STAY_OCCUPANT.age_category` denormalisation (W10 duplicating non-key attributes), `usp_AddOccupant` and `trg_StayOccupant_Rules`, then queries viii-xiv. Full spec: `docs/plans/tickets/M2-spec.md`.

## Acceptance tests
Each is a numbered block in `M2_tests.sql` (start from `M2_tests.todo.sql`) that prints `PASS n` or `FAIL n`; `scripts/verify.sh` must exit 0.
- [ ] T1-T2 `CK_GUEST_dob`: dob tomorrow -> error contains "CK_GUEST_dob"; dob 1990-01-01 -> accepted
- [ ] T3 `fn_AgeCategory`: (2014-06-01, 2026-01-10) -> Child; (2024-11-20, 2026-01-10) -> Infant; (2008-10-17, 2026-10-17) -> Adult; (2010-08-15, 2026-03-05) -> Teen
- [ ] T4 `age_category` backfilled: 5002/4 Child, 5002/5 Infant, 5004/9 Teen, 5010/16 Adult; no NULLs
- [ ] T5 `usp_AddOccupant` stay 5024, guest 26 -> return 0, OUTPUT 'Child', row saved
- [ ] T6 `usp_AddOccupant` stay 5012 (cancelled) -> error contains "not active", nothing saved
- [ ] T7, T11 occupant over `max_occupancy` (single row 5001+guest 6; two rows into 5024) -> error contains "maximum occupancy", nothing saved
- [ ] T8, T9, T13 room left with no adult (remove guest 3 from 5002; remove guest 8 from 5004; child first into empty stay) -> error contains "adult"
- [ ] T10 remove guest 15 from 5010 (guest 16 is 18 that day) -> accepted
- [ ] T12 direct INSERT (5024, 27) -> age_category 'Child'

## Done when
- [ ] Acceptance tests pass in CI.
- [ ] `gshg-sql-review` pass with no blocking findings.
- [ ] Optimisation before/after evidence on 03 volume data saved in `results/`.
- [ ] Queries viii-xiv run with results saved; plain SQL only.
- [ ] Report section drafted (`report-section` skill) and viva sheet written.
- [ ] First commit by 29 Dec (D2 fallback), done by 2 Jan.

## Notes
Lecture: W5 (procedure), W6 (trigger), W10 s11-12 (optimisation), W1/W2 (age bands are derived, not a subtype). Decisions: D2, D6, D11, D12. Glossary terms used: age band, active stay, completed stay, overlap, as-of date.
