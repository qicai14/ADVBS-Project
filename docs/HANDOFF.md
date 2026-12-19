# Handoff (18 Dec 2026, end of overnight autopilot)

Full log of what was done and decided without Lim: `~/Projects/ADVBS/autopilot-log.md` (outside the repo). Nothing is merged. Nothing is posted to GitHub issues.

## Current state
| Area | State |
|---|---|
| Harness (PR #9, `lim/harness`) | AGENTS.md, skills, judge agent, verify.sh/.ps1, CI, rubric, `docs/lecture-tips.md`. CI green. verify.ps1 hardened but never run on Windows. |
| Design v2 + M1 (PR #10, `lim/design-v2`) | Conceptual/EER/logical ERD, base schema v2, GSHG_OPT (D13), M1 on the new base, `M1_report.md` synced to v2 (6,700 words, 18 screenshot placeholders), second constraint, logical reads 1,721 to 31. |
| Slot specs (draft PR #11, `lim/slot-specs`, contains #9 and #10) | M2/M4/M5 specs, issue drafts, starter tests (`*_tests.todo.sql`), judge pass, `report/2-design.md` (900 words), `M1_viva.md`, citations C11/C12 (pages unverified). |
| Judge (`docs/archive/judge-2026-12-18.md`) | Design ~67%, M1 ~80% before the later fixes; specs M2 4/5, M4 4/5, M5 3/5, harness 3/5. Not re-run after the fixes. |

## Review and merge order
1. **#9**: CI green; `scripts/verify.sh` OK; `scripts/sync-skills.sh --check`. Then set `verify / sql` and `verify / skills-sync` as required checks on main.
2. **#10** (retarget to main after #9 merges): verify OK, `M1_tests.sql` 25 PASS, base tests pass; skim `design/erd.md`; M1 report vs code.
3. **#11** (take out of draft last): verify OK; read the three specs; then post the issue drafts yourself (D10).

## Decisions waiting for Lim (recommended option first)
1. ~~Hand-in date~~ **Resolved 18 Dec: 10 Jan 2027.** Keep slots demo-ready by 3 Jan, because presentations may start the week of 4 Jan (D1).
2. **M4 optimisation.** Recommend combining the 1:1 CANCELLATION/NO_SHOW into RESERVATION, in GSHG_OPT only. Alternatives A (repeating groups) and C (clustered index). `M4-spec.md`, section on W10.
3. **GLOSSARY TODOs** (`GLOSSARY.md` lines 11, 14, 15, plus "Blocked room"): completed stay = Checked Out with actual check-out; cancellation rate = by creation year, share now Cancelled; ages 12-17 = Teen; reword "Blocked room" to match M1.
4. **M5 PAYMENT partitioning** changes the PAYMENT PK from a member script. Recommend OK, in GSHG_OPT, Lab 9 style year tables. `M5-spec.md`; judge section C.
5. **Naming convention rename** (PascalCase/camelCase like the labs). Recommend keep current names; the marking scheme does not mention naming. `docs/archive/naming-convention-note.md`.
6. **Child-rate reading**: rate covers ages 12+, each child 2-11 pays 50%, infants free. Recommend keep. PR #10 body, open question 1.
7. **Report numbering of 2.2**: keep the scaffold numbering or renumber after M3 was dropped. Recommend keep and label slots (D7, O10).
8. **Post the issue drafts** (`docs/plans/tickets/M#-issue.md`) once 3 to 7 are settled, so the specs do not change under the owners.
Smaller: M2 "duplicated attribute" is really derived data (judge C); M4 category change with an assigned room; a lecturer-confirmed answer on D13 base exception `STAY.hotel_id`.

## Lim's hands-on tasks
- SSMS screenshots: list of 18 placeholders in `M1_Reservations_Availability/M1_report.md`; plan screenshots for query iv before/after; SSMS database diagram.
- Run `scripts\verify.ps1` on Windows (add `-Server "localhost\SQLEXPRESS"` if needed).
- After merge: required checks on main.
- Rehearse `M1_Reservations_Availability/M1_viva.md` (live-modify drills, recursive CTE, `sp_settriggerorder`, TVP).
- Import `report/2-design.md` into the OneDrive master; paste ERD SVGs (`design/erd-v2-*.svg`); remove M3 from the scaffold; confirm C11/C12 page numbers.

## Teammates
- Send M2 (Brosnan), M4 (Melvin), M5 (Shawn) their `docs/plans/tickets/M#-spec.md` and issue. Each renames `M#_tests.todo.sql` to `M#_tests.sql` in their PR.
- Fallback cut-off **29 Dec**: no commit by then, Lim drafts the slot and the owner learns it from a viva sheet (D2).
- Known spec nits: M4 says 13 tests, has 15; M5 says 15, has 14 (may be fixed; check).

## Where things live
- Worktrees: `~/Projects/ADVBS/wt-harness` (#9), `wt-design` (#10), `wt-specs` (#11). Main clone: `ADVBS-Project`.
- Transcripts (copyrighted, outside repo): `~/Projects/ADVBS/transcripts/`.
- Plans and judge: `docs/plans/`. Decisions: `docs/decisions.md`. Rubric: `docs/rubric.md`.
- Containers: harness `gshg-sql`; phase 2 container on port 14334.

## Kickoff prompt for the next orchestrator session
> Read docs/HANDOFF.md and ~/Projects/ADVBS/autopilot-log.md on lim/slot-specs.
> Apply Lim's answers to the numbered decisions: update GLOSSARY.md, docs/decisions.md and the specs on the right branch, then re-merge upward (#9, #10, #11).
> Run scripts/verify.sh and re-run the judge agent against docs/rubric.md.
> Refresh the PR bodies, then draft the next report sections with doc-writer.
> Do not merge, post issues, or touch main; commit with no Claude attribution.

## Update 18 Dec, end of autopilot
- Judge pass 2 (`docs/archive/judge-2026-12-18.md`, last section): M1 is about 90%; the group is about 55% until M2/M4/M5 are built. Every remaining top fix needs Lim.
- The stack merges cleanly: #10 now contains #9, and #11 contains both. Merge #9 → #10 → #11 in order; CI is green on #9 and #10.
- The autopilot log, with every decision made without Lim, is at `~/Projects/ADVBS/autopilot-log.md` (outside the repo).
- 13:50 sprint: hand-in 10 Jan confirmed everywhere (demo-ready by 3 Jan). README has a "Start here (teammates)" section, plus `.github/copilot-instructions.md`. `report/ASSEMBLY.md` (assembly checklist mapped to the scaffold without M3) and `report/1-introduction.md` (1.1–1.2) are drafted. Open: renumber or drop 2.2; reflections inside the doc or uploaded separately; file naming.
- 14:36 Strict review done, B1 fixed (fn_AvailableRooms uses datetime overlap; test 18; M1 has 25 tests). TODO Lim: add a test-18 row to Table 3.4.1 in M1_report.md and re-take that screenshot. Full list in docs/archive/strict-review-2026-12-18.md.
