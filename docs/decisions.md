# Decisions

Every reading of the brief and every choice that is not obvious from the repo, with its evidence and date. The brief wins; if a decision here conflicts with the brief, raise it with Lim rather than following either silently.
"Lim, 18 Dec" means Lim's answer recorded in `docs/plans/revamp-plan.md` section 7.

## Revamp decisions (18 Dec 2026)

| # | Decision | Evidence | Date |
|---|---|---|---|
| D1 | **Submit 10 Jan 2027 — confirmed by Lim on 18 Dec.** Schedule: slot first commit 29 Dec, slots done and demo-ready by 2–3 Jan (presentations may start the week of 4 Jan), report by 6 Jan, judge and rehearsal 7–9 Jan. | Lim, 18 Dec. The 17 Nov tips recording says "10th of January" twice; the brief still says 3 Jan 2027. Get the lecturer's confirmation in writing. **DISPUTED (note added 18 Dec, not Lim's text):** the 15 Oct lecture (1:13:06-1:14:13) says submit 3 Jan, with presentations in the weeks of 4 and 11 Jan; the 17 Nov "10th" is garbled audio (`docs/lecture-tips.md` conflict 6). **Resolved 18 Dec: Lim confirmed 10 Jan.** | 18 Dec |
| D2 | Hybrid build: each owner builds their own slot from a spec and starter tests. Fallback cut-off **29 Dec**: no commit by then means Lim (with an assistant) drafts it and the owner learns it from a viva sheet. | Lim, 18 Dec. Brief: work the group cannot explain scores zero. | 18 Dec |
| D3 | Skills live in `.agents/skills/`. `scripts/sync-skills.sh` (`.ps1`) copies them into `.claude/skills/`; CI fails if the copies differ. No symlinks. | Lim, 18 Dec. Claude Code reads only `.claude/skills`; Copilot, Antigravity and Codex read `.agents/skills`; Windows checkouts break symlinks. | 18 Dec |
| D4 | The rules M3 owned (rate-period overlap, service charging) go into the base scripts in `sql/`, owned by Lim as group work. | Lim, 18 Dec. | 18 Dec |
| D5 | ERD revamp is moderate: conceptual ERD, EER fragment, logical ERD fixes (plan Phase 2). | Lim, 18 Dec. Lectures W1, W2. | 18 Dec |
| D6 | Reservation outcome is an EER disjoint subtype: CANCELLATION or NO_SHOW. Status `NoShow` is distinct from `Cancelled`. Supersedes O7's no-show model once Phase 2 lands. | Lim, 18 Dec. Lecture W2 (specialisation, disjoint constraint). | 18 Dec |
| D7 | `design/design-review.md` is not submitted. Its assumptions become a short list in report section 1.3; the rest stays as internal notes. | Lim, 18 Dec. 17 Nov tips 00:29-01:44: show the ERD only, no data dictionary, no normalisation walkthrough. | 18 Dec |
| D8 | M1 v2 branch (`academics/advbs-m1-polish-m5-options`): run it, port the proven fixes onto the new base, keep the judge notes, then close the branch. | Lim, 18 Dec. | 18 Dec |
| D9 | The OneDrive `.docx` is the master report. Lim drafts his sections in Markdown and imports them. `report/` holds Markdown drafts only, not a build pipeline. | Lim, 18 Dec. | 18 Dec |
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
