# GSHG hotel reservation database (APU CT004-3-3 Advanced Database Systems, group assignment)

Microsoft SQL Server / T-SQL only. **Submit 10 Jan 2027 (settled: announced by the lecturer in class; D1, P1).** Presentations may start in the week of 4 Jan (15 Oct lecture), so code must be demo-ready by 3 Jan. (`docs/decisions.md` D1)
Group of 4 on a brief written for 5: M1 Lim Qi Cai, M2 Brosnan, M4 Melvin, M5 Shawn. M3 is dropped (lecturer agreed).
Teammates work on Windows with SSMS and use any assistant (Copilot, Antigravity, Codex, Claude Code); this file is the shared rule set for all of them.

The brief (`brief/ADVBS_Assignment Question.docx.md`, from `brief/*.docx`) wins over every other file. Our readings of it, each with its evidence: `docs/decisions.md`. Marking criteria: `docs/rubric.md`. The lecture slides (`lectures/W<n> *.md`; image-only slides are empty, so open the `.pptx`) set the vocabulary the marker expects. `lectures/` is on disk only, never in git (copyright, P14): Lim's clone has it; anyone else asks Lim or reads the slides on Moodle.

## Verify
- `scripts/verify.sh` (Mac/Linux, Docker) or `scripts/verify.ps1` (Windows: local SQL Server, or `-Container gshg-sql`).
  It rebuilds the base database `GSHG` (`sql/01_tables.sql`, `sql/02_data.sql`), then, when `sql/opt/` exists, the optimisation copy `GSHG_OPT` (`sql/opt/00_create_opt_db.sql`, `sql/opt/01_volume_data.sql`, every `M#_optimisation.sql`; D13), then `M1_objects.sql`, the other `M#_objects.sql`, `sql/04_base_tests.sql` and every `M#_tests.sql`. Exit 0 means no error and no `FAIL` line. Stub files and starter tests named `M#_tests.todo.sql` are skipped.
- CI runs the same script on every pull request. Show the verify output as evidence when you say SQL works.
- After editing `.agents/skills/`, run `scripts/sync-skills.sh` (or `.ps1`); CI fails if `.claude/skills` differs.

## Read when
- Writing or reviewing any `.sql`: `docs/sql-conventions.md`, then the `gshg-sql-review` skill.
- Building a member slot (constraint, procedure, function, trigger, tests, queries): the `member-slot` skill.
- Writing report prose or citations: `docs/documentation-style.md` and the `report-section` skill.
- Touching tables, columns or relationships: `design/erd.md` (keys, FK actions, traps, table reasons) and the draw.io diagrams `design/diagrams/*.drawio` (source of truth, uncompressed XML, P2). Edit the `.drawio` (draw.io desktop, or the XML), then run `scripts/export-diagrams.sh`; never edit `design/diagrams/export/`. Verify and CI fail on a stale export.
- Writing or building the report: `report/` (one file per section, order in `report/order.txt`; your files are `report/*-M#-*.md` and `report/reflections/M#-reflection.md`), then `scripts/build-report.sh` (`--text` for a review draft). Wrap every query and test you show in `-- region: <item>` / `-- endregion: <item>`; `scripts/capture-results.sh` (Mac) screenshots them.
- Preparing the demo: `docs/demo-runbook.md`.
- Using a domain term (active stay, overlap, no-show, completed stay, age band): `GLOSSARY.md`.
- Starting or ending a session: `docs/HANDOFF.md`. Planning a ticket: `docs/plans/tickets/TEMPLATE.md`.

## Ownership
- Lim Qi Cai owns `AGENTS.md`, `CLAUDE.md`, `GLOSSARY.md`, `README.md`, `docs/`, `design/`, `sql/`, `scripts/`, `.agents/`, `.claude/`, `.github/`. Anyone else: write the proposed change in your PR description or tell Lim.
- Every other member edits only their own `M#_*` folder. Small changes to shared tables are fine to propose (17 Nov lecture); Lim applies them to `sql/`.
- Work on your own branch; merge to `main` only through a conflict-free pull request that Lim approves, with CI green.
- Commit messages and PR bodies carry no AI co-author or attribution lines.

## Roles (any tool can follow them by hand)
- **Finder**: searches, listings, running a script and quoting the output. No judgement calls.
- **Writer**: report prose from repo facts only; marks a claim that needs a source `[CITE Cn]`.
- **Citation checker**: finds peer-reviewed sources, verifies each DOI/ISBN, returns APA 7. Never invents a reference.
- **Reviewer**: checks a change against its ticket and `docs/sql-conventions.md` (`gshg-sql-review`).
- **Judge**: a fresh session that has not seen the work being made; grades only against `docs/rubric.md` and edits nothing.

## Gotchas
- `M1_objects.sql` adds `STAY.hotel_id`; every other member's script depends on it, so it runs first.
- `trg_Stay_SyncHotel` (M1) updates STAY, so other AFTER UPDATE triggers on STAY act only when their own columns changed (`IF UPDATE(col)`).
- Scripts run unchanged in SSMS and in sqlcmd: no file paths, no SQLCMD-mode commands, `GO` batches, ASCII only, `QUOTED_IDENTIFIER ON`.
- Every member must explain every line of their own work: unexplained triggers and procedures score zero (brief). Drafts made for a member come with a viva sheet.
- The master report is the OneDrive `.docx`; `report/` is the single source and `build/GSHG-report.docx` (gitignored) is what gets pasted in. `submissions/*.docx` is the scaffold the build takes its styles from.
- Rules enforced by CI (`verify / rules`): no AI attribution in commit messages (`scripts/check-attribution.sh`; local hook: `git config core.hooksPath .githooks`), and only Lim changes the files under "Ownership".
