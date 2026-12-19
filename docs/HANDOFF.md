# Handoff (19 Dec 2026, phase 3 paused at the usage limit)

Phase 3 task: `~/Projects/ADVBS/phase3/phase3-task.md` (fixes from the 19 Dec audit, `docs/plans/audit-2026-12-19.md`). Order A, H, G, B, C, D, I, E, F. This session stopped at 75% of the 5-hour window, as the task requires. Nothing is merged; no issue or comment is posted.
Decisions: `docs/decisions.md` (Cai's 19 Dec answers P1-P15; choices taken without Cai X1-X10). Old overnight log: `docs/autopilot-log.md`.

## State
| Part | State |
|---|---|
| A records | Done. P1-P15 recorded; hand-in 10 Jan settled everywhere; audit and autopilot log in the repo. |
| H restructure | Done. `report/` is the one source (`report/order.txt`, 40 files, M3 removed); `scripts/build-report.sh` builds `build/GSHG-report.docx` + `build/reflection-M#.docx` (`--text` draft, `--strict` gate); `{{shot:M1-<item>}}` directives and `-- region:` markers in all four M1 `.sql` files; brief is `brief/ADVBS_Assignment Question.docx.md`; reviews in `docs/archive/`; `lectures/` untracked (on disk); duplicate `M#_tests.sql` stubs removed; `docs/status.md` folded in here. |
| G draw.io | Done. `design/diagrams/erd-1-conceptual`, `erd-2-eer-outcome`, `erd-2b-eer-crowsfoot`, `erd-3-logical` (`.drawio`, uncompressed); exports by `scripts/export-diagrams.sh` (CI and verify check they are current via `export/<name>.sha1`); Mermaid blocks and `design/erd-v2-*.svg` removed; `design/erd.md` and `report/2-design.md` link the exports. Entity/relationship counts match the old Mermaid (24/31 conceptual, 24/35 logical, 128 attribute rows). To check by eye: conceptual (~1,700 px) and logical (~3,300 px) are small at A4; edges use fixed waypoints, so re-route after moving a table. erd.md inconsistencies found: conceptual lacks HOTEL-STAY, STAY-RESERVATION_SERVICE, STAY-ADDITIONAL_CHARGE and the old/new ROOM_CATEGORY-RESERVATION_CHANGE links; relationship names differ between conceptual and logical ("reserves rooms as" vs "contains"); figures 2a/2b omit the subtype `status` column. |
| B M1 fixes | **Not started.** |
| C spec fixes | Done (P5-P7 stated; `usp_RecordNoShow` required, M4 tests 16-17; M2 technique "precompute derived data"; Teen/NoShow/D12 justification lines). Melvin adds tests 16-17 to `M4_tests.todo.sql`. `M4-spec.md:59` still says "Proposed (Lim to confirm)" for the room-category check. |
| D harness | Done except two items: rubric verbatim (no LAG line exists in the brief, X9); judge pinned (`docs/judge-prompt.md`, writes only its given path); verify runs every query by region and fails on zero rows (`.sh` tested; `.ps1` written, runs first in CI because pwsh is not on the Mac); demo runbook skeleton; CI `rules` job (attribution, ownership, diagram exports) and `.githooks/commit-msg`; CI SA password generated per run. **Left:** C11/C12 page numbers with `citation-researcher`; point `doc-writer`/`citation-researcher` agents at the new report paths (`.claude/agents/citation-researcher.md:25`). |
| I screenshots | **Not started.** |
| E Mac housekeeping | **Not started.** |
| F verify, judge, reviewer, PR | Draft PR opened (see below); verify green at the last commit except the diagram check while exports were missing. Judge, reviewer and PR bodies of #9-#11 not done. |

## Next session: remaining work, in order
1. **B (M1, audit 4-9):** query i must use the datetime overlap of `fn_AvailableRooms`/`trg_Stay_NoOverlap` (`M1_queries.sql` region q1) + a late-checkout test; make "same logic as query i" true in `M1_objects.sql`, `report/3.5.1-M1-*.md`, `M1_viva.md`. Replace query vii (P12) with a plain SELECT/JOIN/GROUP BY (e.g. demand by weekday or booking lead time) that shows non-trivial rows on seed data; update `report/3.6.1-M1-queries.md`, viva, results. Re-measure query iv with the same join shape before/after, `SET STATISTICS TIME ON`, save both actual plans under `M1_Reservations_Availability/results/`, report per-table reads honestly (`report/3.3.1-M1-optimisation.md`). Move the AFTER vs INSTEAD OF reasons from `M1_viva.md` into `report/2.6.1-M1-design.md`. Table 3.4.1 rows for test 18 and new tests; regenerate viva line references with a script. Reflection `report/reflections/M1-reflection.md`: correct numbers and facts (24 tables, test count, 2 constraints, 4 triggers, not merged, active definition, done vs future, keep `IX_STAY_room_dates` with the reason, P13); keep the `[Lim: ...]` markers; do not write Cai's own account. Backlog from `drafts-for-cai` (X3): tests for two overlapping MAINTENANCE rows and a rate gap; check whether `trg_Stay_SyncHotel` nest-fires `trg_Stay_NoOverlap`.
2. **I:** `scripts/capture-results.sh` (VS Code + MSSQL extension via AppleScript, `screencapture -l <window id>`, fixed window size/theme; also `sqlcmd` text to `M#_*/results/M#-<item>.txt` from the same run). Regions to capture: M1 q1-q7, code-*, test-*, tests, opt-before, opt-after (list: `grep -h 'region:' M1_*/*.sql`). macOS asks for Screen Recording and Accessibility for the app running the script: ask Cai once to grant them in System Settings; never change them yourself. Fallback: computer-use; never mock a result pane.
3. **E:** skill-lock entries for the 18 skills in `~/.agents/skills` (cai lock procedure, read `~/Projects/cai-home/AGENTS.md`); `VAULT_DATA=~/vault-data` (create) and `~/.local/bin` on PATH in `~/.zshrc`; rerun `uv run doctor.py` in `~/Projects/cai-home`.
4. **D leftovers** (above), then **F:** `scripts/verify.sh` green; `cai:judge` (pinned: opus, high, `docs/judge-prompt.md`, output path `docs/plans/judge-2026-12-<dd>.md`) against the brief's marking scheme; `cai:reviewer` on the PR diff (`docs/plans/review-2026-12-<dd>.md`); fix Blocking findings; refresh PR bodies of #9-#11 and the phase 3 PR; final five-field report to Cai, also saved to `~/Projects/ADVBS/phase3/report.md`.

## Open for Cai (carried over from `docs/status.md`)
- Cover page: full names, TP numbers, intake code, lecturer name (`report/0-cover.md`).
- Lowest SQL Server engine version in the team (`SELECT @@VERSION;`).
- Posting the M2/M4/M5 issues (`docs/plans/tickets/M#-issue.md`) waits for Cai's separate yes (P11, D10).
- Delete branch `academics/advbs-m1-polish-m5-options` when ready (X3).
- Teammates: fallback cut-off 29 Dec (D2); each renames `M#_tests.todo.sql` to `M#_tests.sql` in their PR.

## Where things live
- Branch `lim/phase3` in the main clone (X2), stacked on `lim/slot-specs` (#11). Other worktrees: `~/Projects/ADVBS/wt-harness` (#9), `wt-design` (#10), `wt-specs` (#11).
- SQL Server: container `gshg-sql` on port 1433 (`scripts/verify.sh`).
- Lecture slides and transcripts: `lectures/` (on disk, gitignored) and `~/Projects/ADVBS/transcripts/`.

## Kickoff prompt for the next session
> Read docs/HANDOFF.md on branch lim/phase3 and ~/Projects/ADVBS/phase3/phase3-task.md (the task; its "Do not" list still applies).
> Continue phase 3 from "Next session: remaining work": B, then I, E, the D leftovers, then F.
> Check usage before each fan-out; at 75% of the 5-hour window start nothing new and rewrite docs/HANDOFF.md.
> Do not merge, push to main, post issues or comments, or add AI attribution. Scores only from cai:judge.
