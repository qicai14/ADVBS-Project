# Status

As of 18 Dec 2026. Submit 3 Jan 2027 (15 Oct lecture; brief); D1 '10 Jan' disputed — Lim to confirm with lecturer. Current only: decisions live in `docs/decisions.md`, the plan in `docs/plans/revamp-plan.md`.

| Area | State | Next |
|---|---|---|
| M1 (Lim) | Objects, 21 tests PASS on the v2 base (`scripts/verify.sh`), queries i-vii, report draft and reflection. v2 fixes (as-of date, query vii, `fn_AvailableRooms`) ported on `lim/design-v2` (PR #10). | Merge #10; update the report's M1 results to the as-of data. |
| M2, M4, M5 | Specs, issue drafts and starter tests (`M#_tests.todo.sql`, skipped by verify) on `lim/slot-specs`. | Lim reviews, picks the M4 optimisation, posts the issues (D10); owners build; fallback cut-off 29 Dec (D2). |
| Design | v2 in `design/erd.md`: conceptual ERD, EER outcome fragment (CANCELLATION / NO_SHOW disjoint subtypes; a no-show is status `NoShow` plus a NO_SHOW row, never `Cancelled`, D6), logical ERD, traps, assumptions. | Merge #10. |
| Base scripts | `sql/01_tables.sql`, `02_data.sql`, `04_base_tests.sql` (v2) run clean on SQL Server 2022; every FK has an explicit ON DELETE/ON UPDATE action (base test B8); the former M3 rules are base triggers (D4). Volume data (with cancellations and no-shows) now loads only into the optimisation copy `GSHG_OPT` (`sql/opt/`, D13); verify builds both databases. | Merge #10. |
| Harness | AGENTS.md, skills, judge, verify scripts and CI (this PR). | Lim reviews; make `verify` a required check on `main`. |
| Report | OneDrive `.docx` master is a scaffold that still lists M3. | Phase 4 from 24 Dec. |

Open questions (owner: Lim unless noted):
- Lim to confirm the hand-in date with the lecturer in writing: 15 Oct recording says 3 Jan, D1 says 10 Jan (disputed; plan to 3 Jan). "Separate database" for optimisation is settled by D13 (29 Oct recording).
- Full names, TP numbers, intake code and lecturer name for the cover page.
- Lowest SQL Server engine version in the team (`SELECT @@VERSION;`); sets the T-SQL feature floor.
- Ages 12-17 category (M2), cancellation rate and completed stay definitions (`GLOSSARY.md` TODOs; proposals in the M2, M4, M5 specs).
- M4 optimisation strategy: options A-C in `docs/plans/tickets/M4-spec.md` section 3 (the old "merge CANCELLATION / NO_SHOW into RESERVATION" contradicts D6).
