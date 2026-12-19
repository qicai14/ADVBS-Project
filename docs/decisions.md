# Decisions

Every reading of the brief and every choice that is not obvious from the repo, with its evidence and date. The brief wins; if a decision here conflicts with the brief, raise it with Lim rather than following either silently.
"Lim, 18 Dec" means Lim's answer recorded in `docs/plans/revamp-plan.md` section 7. "Cai, 19 Dec" means Cai's (Lim Qi Cai's) answers in the phase 3 task of 19 Dec. The log of what the overnight autopilot (17-19 Dec) decided alone is `docs/autopilot-log.md`.

## Phase 3 decisions (19 Dec 2026)

| # | Decision | Evidence | Date |
|---|---|---|---|
| P1 | Hand-in **10 Jan 2027** is settled (see D1). Every "needs written evidence" TODO, risk line and question about the date is removed from the repo. Slots demo-ready by 3 Jan. | Lecturer, announced in class; Cai, 19 Dec. | 19 Dec |
| P2 | **Diagrams use draw.io, not Mermaid.** Source of truth: `design/diagrams/*.drawio` (uncompressed XML, one file per diagram); exports in `design/diagrams/export/` made only by `scripts/export-diagrams.sh`. Replaces the October rule "Mermaid is the source of truth". | Cai, 19 Dec. | 19 Dec |
| P3 | AI-assisted writing is allowed with no disclosure. `humanizer` and `academic-research-skills` stay enabled. | Cai, 19 Dec. | 19 Dec |
| P4 | The repo **stays public**. It was created private on 19 Oct (Windows session, with Cai's yes) and was most likely made public on 19 Oct (Mac session) to get branch protection, which GitHub Free allows only on public repos; that change was never logged. | Cai, 19 Dec; audit 19 Dec finding 1 and addendum. | 19 Dec |
| P5 | M4 optimisation: combine the 1:1 CANCELLATION and NO_SHOW into RESERVATION, in `GSHG_OPT` only (base keeps the D6 subtypes). | Cai, 19 Dec (HANDOFF decision 2, recommended option). | 19 Dec |
| P6 | GLOSSARY: completed stay = status `Checked Out` with an actual check-out; cancellation rate = of reservations created in the year, the share now `Cancelled`; ages 12-17 = Teen; "Blocked room" reworded to match `M1_objects.sql`. | Cai, 19 Dec (HANDOFF decision 3). | 19 Dec |
| P7 | M5 optimisation: horizontal partitioning of PAYMENT into year tables (Lab 9 style), in `GSHG_OPT` only; the PK change happens there, never in base. | Cai, 19 Dec (HANDOFF decision 4). | 19 Dec |
| P8 | Keep the current table and column names (no PascalCase rename). | Cai, 19 Dec (HANDOFF decision 5); `docs/archive/naming-convention-note.md`. | 19 Dec |
| P9 | Child-rate reading kept: the rate covers ages 12+, each child 2-11 pays 50%, infants free. | Cai, 19 Dec (HANDOFF decision 6). | 19 Dec |
| P10 | Keep the scaffold's report numbering (M3 sections removed, not renumbered) and label each part with its slot and owner. | Cai, 19 Dec (HANDOFF decision 7); O10. | 19 Dec |
| P11 | The M2/M4/M5 specs stay as written (not trimmed); the teammates deliver from them. Posting the issues waits for Cai's separate yes. | Cai, 19 Dec. | 19 Dec |
| P12 | M1 query vii (two recursive CTEs, 0-3% occupancy on seed data) is replaced by a plain SELECT/JOIN/GROUP BY query with visible results on the seed data. | Cai, 19 Dec; audit finding 8. | 19 Dec |
| P13 | Keep `IX_STAY_room_dates` (reverses the 22 Oct "skip the index" choice); the M1 reflection says why. | Cai, 19 Dec. | 19 Dec |
| P14 | Restructure (all four approved): (1) `report/` is the one report source in the scaffold's order, built by `scripts/build-report.sh` (pandoc, reference docx from the scaffold) into `build/`; (2) SQL excerpts, results and figures are inserted by the build from marked regions, `results/*.txt` and the diagram exports, never copied by hand; (3) the generated `brief/ADVBS_Assignment Question.docx.md` replaces `brief/ADVBS_Assignment Question.docx.md`, `docs/HANDOFF.md` folds into `docs/HANDOFF.md`, review and judge files move to `docs/archive/`, duplicate `M#_tests.sql` stubs go; (4) `lectures/` leaves git (kept on disk, gitignored; history not rewritten). Supersedes D9's "drafts only". | Cai, 19 Dec. | 19 Dec |
| P15 | Every query, test and optimisation run in the report has a real screenshot of the IDE result (VS Code with the MSSQL extension), captured by `scripts/capture-results.sh` from the same run that writes `results/*.txt`. Never drawn or mocked. | Cai, 19 Dec. | 19 Dec |

## Revamp decisions (18 Dec 2026)

| # | Decision | Evidence | Date |
|---|---|---|---|
| D1 | **Submit 10 Jan 2027 (settled).** The lecturer announced the 10 Jan hand-in in class; Cai confirmed it on 18 and 19 Dec. No written evidence is needed. Schedule: slot first commit 29 Dec, slots done and demo-ready by 2-3 Jan (presentations may start the week of 4 Jan), report by 6 Jan, judge and rehearsal 7-9 Jan. | Lecturer in class (word of mouth); Cai, 18 Dec and 19 Dec (P1). The brief's printed date (3 Jan 2027) is superseded. | 18 Dec, settled 19 Dec |
| D2 | Hybrid build: each owner builds their own slot from a spec and starter tests. Fallback cut-off **29 Dec**: no commit by then means Lim (with an assistant) drafts it and the owner learns it from a viva sheet. | Lim, 18 Dec. Brief: work the group cannot explain scores zero. | 18 Dec |
| D3 | Skills live in `.agents/skills/`. `scripts/sync-skills.sh` (`.ps1`) copies them into `.claude/skills/`; CI fails if the copies differ. No symlinks. | Lim, 18 Dec. Claude Code reads only `.claude/skills`; Copilot, Antigravity and Codex read `.agents/skills`; Windows checkouts break symlinks. | 18 Dec |
| D4 | The rules M3 owned (rate-period overlap, service charging) go into the base scripts in `sql/`, owned by Lim as group work. | Lim, 18 Dec. | 18 Dec |
| D5 | ERD revamp is moderate: conceptual ERD, EER fragment, logical ERD fixes (plan Phase 2). | Lim, 18 Dec. Lectures W1, W2. | 18 Dec |
| D6 | Reservation outcome is an EER disjoint subtype: CANCELLATION or NO_SHOW. Status `NoShow` is distinct from `Cancelled`. Supersedes O7's no-show model once Phase 2 lands. | Lim, 18 Dec. Lecture W2 (specialisation, disjoint constraint). | 18 Dec |
| D7 | `design/design-review.md` is not submitted. Its assumptions become a short list in report section 1.3; the rest stays as internal notes. | Lim, 18 Dec. 17 Nov tips 00:29-01:44: show the ERD only, no data dictionary, no normalisation walkthrough. | 18 Dec |
| D8 | M1 v2 branch (`academics/advbs-m1-polish-m5-options`): run it, port the proven fixes onto the new base, keep the judge notes, then close the branch. | Lim, 18 Dec. | 18 Dec |
| D9 | The OneDrive `.docx` is the master report. ~~`report/` holds Markdown drafts only, not a build pipeline.~~ Superseded by P14: `report/` is the one report source and `scripts/build-report.sh` builds the docx that is pasted into OneDrive. | Lim, 18 Dec. | 18 Dec |
| D10 | Ticket drafts are written locally in `docs/plans/tickets/`; Lim posts them as GitHub issues. | Lim, 18 Dec. | 18 Dec |
| D11 | ~~Open:~~ what "separate database" means for the optimisation work. **Resolved by D13.** | 17 Nov tips 04:39-04:51, 06:37-06:57 (garbled). | 18 Dec |
| D12 | Each slot adds one T-SQL function as well as its stored procedure. | Lim, 18 Dec. Brief: "create and use T-SQL feature (choose from: stored procedure; or function)". | 18 Dec |
| D13 | Optimisation is **simulated in a separate database** (`GSHG_OPT`), built by `sql/opt/00_create_opt_db.sql` from the same `01_tables.sql` and `02_data.sql` plus the volume generator. Each member's strategy (denormalised column, combined or partitioned table, index) and its before/after evidence live there. The base database `GSHG` keeps the 10-20 row demo data and no optimisation DDL, with one exception: `STAY.hotel_id` (M1) stays in base because it is also the direct STAY-HOTEL relationship against the chasm trap and M2/M4/M5 use it; M1's gain is still measured in `GSHG_OPT` (`M1_optimisation.sql`). Resolves D11. | Lecture 29 Oct 0:14:24, 0:22:00, 0:23:31 ("use a separate database to simulate"); 15 Oct 1:27 and 29 Oct 0:15 (10-15 rows per table); 9 Dec 0:17 (effect needs big tables). `docs/lecture-tips.md` conflicts 1 and 4. | 18 Dec |

## Earlier decisions (Oct-Nov 2026)

| # | Decision | Evidence | Date |
|---|---|---|---|
| O1 | Each of the 4 members picks one slot; the unpicked slot is dropped. Slots: M1 Lim Qi Cai, M2 Brosnan, M4 Melvin, M5 Shawn. M3 (rates and services) dropped and its folder removed. | Lecturer, in class; 17 Nov tips 06:07-06:26 ("with fewer than five members you may choose any slots"). Commit `a94577d`. | 19 Oct |
| O2 | Everyone, Lim included, works on a branch and merges by pull request; Lim approves; `main` is protected. | Group agreement. `README.md`, `.github/CODEOWNERS`. | 19 Oct |
| O3 | Teammates use SSMS 22 on Windows; Lim uses SQL Server 2022 in Docker. Scripts must run in both. | Group agreement. | 19 Oct |
| O4 | "Optimisation strategy" means the W10 lecture's techniques (denormalisation: duplicating attributes, combining relations, partitioning), each member a distinct one, justified in the design section without SQL and implemented later. | Brief design section ("No SQL needed in this part"); lecture W10; 17 Nov tips: optimisation is taught in labs 9-10. | 19 Oct |
| O5 | M1 shared rules other members must match: active stay, overlap predicate, maintenance blocking (definitions in `GLOSSARY.md`). | Commit `ada454c`; `M1_objects.sql`. | 23 Oct |
| O6 | STAY triggers: `trg_Stay_SyncHotel` (M1) runs first and updates STAY, so other AFTER UPDATE triggers on STAY act only when their own columns changed. | `M1_objects.sql`. | 23 Oct |
| O7 | Test-data assumptions (state them in the report): money is Malaysian ringgit, shown as RM, `currency_code` keeps ISO `MYR`; `noshow_charge_pct` is a % of the booked room charge; a no-show is status `Cancelled` plus a `NO_SHOW` row (replaced by D6). | `sql/02_data.sql` header. | 19 Oct |
| O8 | Cite peer-reviewed sources found on Google Scholar, verified by DOI or ISBN; never cite lecture slides. Prefer sources from the last 5 years. | `docs/documentation-style.md`; commit `e06b7a8`. | 22 Oct |
| O9 | Each member's 7 queries are plain SELECT and JOIN (query 5 adds ROLLUP or CUBE); no procedures or triggers inside them. Window functions are allowed but not required. With M3 dropped the group delivers 28 queries. | 17 Nov tips 05:39-06:05; 22 Oct 0:56-0:58 ("select, join"). | 17 Nov |
| O10 | One group document; each member's parts labelled with their name and slot. | 17 Nov tips 01:49-02:08, 05:00-05:36. | 17 Nov |

## Taken without Cai (phase 3, 19 Dec 2026)

Choices made during the phase 3 run where the task left the route open. Each can be reversed in review.

| # | Decision | Why | Date |
|---|---|---|---|
| X1 | The autopilot log is copied to `docs/autopilot-log.md`; the original `~/Projects/ADVBS/autopilot-log.md` is left in place (Cai's rule: copy in, do not move). | Task A; global rule on folders. | 19 Dec |
| X2 | Phase 3 works on `lim/phase3` in the main clone (`ADVBS-Project`), not a new worktree. | The main clone was clean; fewer containers and folders. | 19 Dec |
| X3 | From branch `academics/advbs-m1-polish-m5-options` (`drafts-for-cai/`) only these were still useful and not in the repo: two untested cases (two overlapping MAINTENANCE rows; a rate gap) and a note that `trg_Stay_SyncHotel`'s UPDATE may nest-fire `trg_Stay_NoOverlap` (taken into the M1 test backlog in `docs/HANDOFF.md`); M5 option D (Cai owns only `trg_Stay_BlockMaintenance` if M5 stalls) as a D2 fallback note. Everything else was already ported (D8). The branch is left for Cai to delete. | Task H3; Sonnet comparison of the branch with the working tree. | 19 Dec |
| X4 | Report directives: `{{shot:M#-item|caption}}` renders the IDE screenshot in the submission build (lecturer: code as screenshots, no pasted code) and the SQL region text plus `results/M#-item.txt` in `--text` review builds. This is how "the build inserts SQL excerpts and outputs" (P14.2) and "code as screenshots" (29 Oct tip) both hold. | P14, P15, `docs/documentation-style.md`. | 19 Dec |
| X5 | Reflections live in `report/reflections/M#-reflection.md` and build as separate files `build/reflection-M#.docx`, because whether they go inside the group document is still open (`report/ASSEMBLY.md`). | Task H1. | 19 Dec |
| X6 | CI starts its own SQL Server container in a step with a password generated per run (`openssl rand`, masked) instead of a repo secret: nothing to rotate, nothing stored. | Task D. | 19 Dec |
| X7 | The CI ownership check protects Cai's list plus `README.md`, `sql/`, `scripts/` and `.githooks/` (already Lim's in AGENTS.md "Ownership"). `report/` is not blocked (members write their own sections there) but CODEOWNERS routes it to Lim. | Task D; AGENTS.md. | 19 Dec |
| X8 | `scripts/verify.sh` counts and runs each query by its `-- region: qN` markers; a non-stub `M#_queries.sql` without markers fails. Same regions as the screenshots. | Task D, I. | 19 Dec |
| X9 | The audit (finding 15) said the rubric dropped a "window functions such as LAG" line; neither the generated `docx.md` nor the raw `word/document.xml` of the brief contains "LAG" or "window function", so nothing was added. The rubric's sections 1-3 are now the brief's text verbatim. | Checked 19 Dec with `unzip -p ... word/document.xml`. | 19 Dec |
| X10 | M2's technique is named "precompute derived data" everywhere (W10 slide 20, Table 18.1): `age_category` is computed from `dob` and the check-in date, not copied from a parent row. M4 gains required tests 16-17 for `usp_RecordNoShow` (spec says 17; Melvin adds them to `M4_tests.todo.sql`). | Task C; `lectures/W10 Optimization Strategy.md:115-117`. | 19 Dec |
