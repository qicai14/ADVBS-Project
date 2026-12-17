# Status

As of 18 Dec 2026. Submit 3 Jan 2027 (15 Oct lecture; brief); D1 '10 Jan' disputed — Lim to confirm with lecturer. Current only: decisions live in `docs/decisions.md`, the plan in `docs/plans/revamp-plan.md`.

| Area | State | Next |
|---|---|---|
| M1 (Lim) | Objects, 24 tests, queries i-vii, optimisation evidence and report synced to v2 on PRs #9-#11 (open, unmerged). | Merge #9, #10, #11; fill 12 report screenshots. |
| M2, M4, M5 | Starter stubs; specs in `docs/plans/tickets/` (PR #11, open). | Owners build; fallback cut-off 29 Dec (D2). |
| Design | ERD v2 and logical design in `design/erd.md` (PR #10, `lim/design-v2`, open). | Merge #10. |
| Base scripts | `sql/01_tables.sql`, `sql/02_data.sql` run clean on SQL Server 2022. Orphaned M3 rules unowned until D4 lands. | Phase 2. |
| Harness | AGENTS.md, skills, judge, verify scripts and CI (PR #9, open). | Lim reviews; make `verify` required on `main`. |
| Report | OneDrive `.docx` master is a scaffold that still lists M3. | Phase 4 from 24 Dec. |

Open questions (owner: Lim unless noted):
- Lim to confirm the hand-in date with the lecturer in writing (D1, 3 Jan vs 10 Jan) and what "separate database" means for optimisation (D11).
- Full names, TP numbers, intake code and lecturer name for the cover page.
- Lowest SQL Server engine version in the team (`SELECT @@VERSION;`); sets the T-SQL feature floor.
- Ages 12-17 category (M2), cancellation rate and completed stay definitions (`GLOSSARY.md` TODOs).
