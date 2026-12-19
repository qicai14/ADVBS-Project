# GSHG hotel database (ADVBS group assignment)

## Start here (teammates)

1. Install Git, VS Code and SSMS. Clone: `git clone https://github.com/qicai14/ADVBS-Project.git` and open the folder in VS Code.
2. Make your branch. After Lim merges PRs #9-#11: `git switch -c <name>/m#-slot origin/main` (e.g. `brosnan/m2-slot`). If `origin/main` has no `docs/plans/tickets/M2-spec.md` yet, base it on `origin/lim/slot-specs` instead.
3. Read your spec `docs/plans/tickets/M#-spec.md` (M2 Brosnan, M4 Melvin, M5 Shawn).
4. In your `M#_` folder replace the stub with the todo file: `git mv -f M#_tests.todo.sql M#_tests.sql` (the stub `M#_tests.sql` already exists, so a plain rename fails; do it only once your objects exist), then build your objects in `M#_objects.sql`.
5. Check your work (SSMS with SQLEXPRESS, Windows login): `powershell -ExecutionPolicy Bypass -File scripts\verify.ps1 -Server "localhost\SQLEXPRESS"`. It rebuilds the database and must end with no FAIL.
6. Ask Copilot (Agent mode) or Antigravity for help. VS Code Copilot reads the root `AGENTS.md` by default (setting `chat.useAgentsMdFile`; check it is on). In Antigravity, mention the file in your prompt. Example: "Read AGENTS.md and docs/plans/tickets/M2-spec.md, then help me write the constraint in M2_objects.sql; don't edit other folders."
7. Save: `git add M2_Guests_Occupancy` then `git commit -m "M2: constraint"` then `git push -u origin HEAD`. On GitHub open a pull request into `main`. Never push to `main`.
8. CI (GitHub Actions) must show a green tick on your PR. If red, open the log, fix, push again. Lim reviews and merges.
9. Dates: first commit **29 Dec**, demo-ready **3 Jan**, hand-in **10 Jan**.

## Where you work

Each member edits **only their own folder**:

| Folder | Role | Who |
|--------|------|-----|
| `M1_Reservations_Availability/` | Reservations and room availability | Lim Qi Cai |
| `M2_Guests_Occupancy/` | Guests and room occupancy | Brosnan |
| `M4_Changes_Cancellations_NoShows/` | Changes, cancellations and no-shows | Melvin |
| `M5_Billing_Payments_Maintenance/` | Billing, payments and maintenance | Shawn |

We are 4, so M3 (rates and services) is not done (lecturer agreed).

**Submit 10 Jan 2027 (settled: announced by the lecturer in class; D1, P1).** Presentations may start in the week of 4 Jan (15 Oct lecture), so code must be demo-ready by 3 Jan. Your slot should be done by **2 Jan**, with a first commit by **29 Dec** (`docs/decisions.md` D1, D2).

Your folder has these files (`M#` is your slot):
- `M#_objects.sql`: your constraint, stored procedure, function and trigger. No optimisation here.
- `M#_tests.sql`: shows your procedure, trigger and constraint working and rejecting bad data.
- `M#_queries.sql`: your 7 queries; output saved in `results/`.
- `M#_optimisation.sql`: your optimisation strategy, run in the separate database GSHG_OPT.
- `results/`: saved output of your queries and optimisation runs.
- `M#_viva.md`: your viva sheet.
- Your report sections are files in `report/` carrying your slot, e.g. `report/2.5.2-M2-optimisation-strategy.md`; reflection in `report/reflections/M#-reflection.md`.

What to build for your role: your spec `docs/plans/tickets/M#-spec.md` (or the GitHub issue). Shared terms (active stay, no-show, age bands): `GLOSSARY.md`.

## Read-only for you

Everything outside your folder. If something there is wrong or missing (a table, a column, test data), tell Lim or describe the change in your pull request; Lim updates the shared scripts.

## How to run (SSMS 22)

1. Open and run `sql/01_tables.sql` (creates the `GSHG` database from scratch, with the group's base rules).
2. Run `sql/02_data.sql` (scenario test data, 10-20 rows per table; the header lists every scenario). Optimisation work uses a separate database (D13): right after 01 and 02, run `sql/opt/00_create_opt_db.sql` (copies GSHG to `GSHG_OPT`) and `sql/opt/01_volume_data.sql` (about 2,000 generated past stays, `GSHG_OPT` only), then each `M#_*/M#_optimisation.sql`.
3. Run `M1_Reservations_Availability/M1_objects.sql` (it adds a column your scripts may rely on), then your own `M#_objects.sql`, then your queries and tests. `sql/04_base_tests.sql` tests the base rules.

Rerun steps 1–3 any time to get a clean database. The test data's "today" is 19 Oct 2026: use a `@as_of DATE = '2026-10-19'` parameter, not `GETDATE()`, in date-sensitive queries.

Or run everything and every member's tests in one go (PowerShell, from the repo folder):
`powershell -ExecutionPolicy Bypass -File scripts\verify.ps1` (add `-Server "localhost\SQLEXPRESS"` for a named instance). It ends with `VERIFY OK` or `VERIFY FAILED` and the failing lines. GitHub runs the same check on every pull request; a red check means a test printed `FAIL` or a script errored.

## Run on Windows (SSMS, no Docker)

1. Install sqlcmd if `sqlcmd -?` fails: `winget install sqlcmd`, then open a new terminal.
2. From the repo folder: `powershell -ExecutionPolicy Bypass -File scripts\verify.ps1`. It tries `localhost`, then `.\SQLEXPRESS`; force one with `-Server "localhost\SQLEXPRESS"`.
3. Windows login is the default; for a SQL login add `-SqlAuth -User sa` (it asks for the password).
4. Files may be saved as UTF-8 with or without BOM; non-ASCII characters are reported as `file:line`. It exits non-zero and prints `VERIFY FAILED: ...` on any sqlcmd error, any `FAIL` line, or if no scripts ran.

## Saving your work (Git)

Nobody commits or pushes to `main` (it is protected, Lim included). Work on the branch you made in step 2 and merge through a pull request:

1. Commit only files in your folder, then `git push -u origin HEAD`.
2. On GitHub, open a pull request into `main`.
3. Lim reviews and approves. Merge only when GitHub says there are no conflicts; if it shows conflicts, ask Lim.

To get the latest: `git fetch` then `git merge origin/main` on your branch.

## Rules

- SQL style: `docs/sql-conventions.md`. Report style: `docs/documentation-style.md`.
- Using an AI assistant? Copilot, Antigravity, Codex and Cursor read `AGENTS.md` and the skills in `.agents/skills/` automatically. Claude Code reads `CLAUDE.md` (which imports `AGENTS.md`) and turns on two plugins (`academic-research-skills`, `humanizer`) after the folder-trust prompt.
- Whatever drafts your code or text, you must be able to explain every line in the demo: unexplained work scores zero.

Note: `.vscode/settings.json` ships a Mac/Docker-only connection (localhost,1433, sa, container `gshg-sql`). On Windows, create your own SSMS connection instead.
