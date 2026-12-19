# ADVBS revamp plan (draft for Lim, 18 Dec 2026)

Status: **planning; decisions recorded 18 Dec (section 7).** Hand-in: **10 Jan 2027**, confirmed by Lim 18 Dec. Slots demo-ready by 3 Jan (presentations may start the week of 4 Jan).

Evidence: five read-only audits from 18 Dec, in the scratchpad: `harness-baseline.md`, `cai-workflow.md`, `assignment-audit.md`, `sql-docs-audit.md`, `skills-report.md`. The 17 Nov lecture tips (`cai-home/reports/academic/ADVBS-lecture-tips-2026-11-17.md`) and the cai-home `ADVBS-revamp.md` rubric map are reused here, not re-derived.

## 1. Where we stand (one screen)

| Area | State | Grade risk |
|---|---|---|
| M1 (Lim) | Code, 16 tests, queries i–vii and a report are done. The earlier judge scored it 34/40. A v2 sits unmerged on `academics/advbs-m1-polish-m5-options`; it fixes query vii and replaces `GETDATE()` with an as-of date, but has never been run. | Low. Results in the report no longer reproduce, because `GETDATE()` moves. |
| M2, M4, M5 | Still the 19 Oct starter stubs. No member branches and no commits. | **Critical:** 21 queries and 3 sets of constraint, procedure, trigger and strategy are missing. |
| Group report (.docx) | Empty scaffold that still lists M3. | High (design is 30%). |
| ERD / logical design | Decent entity set, per-night pricing and W10 allocation (keep). Problems: no true conceptual level (M:N), no EER subtypes, no-show stored as "Cancelled" plus a NO_SHOW row, optionality differs from the DDL, `STAY.hotel_id` missing, and charges, discounts and child rate not modelled. | Medium to high. |
| Spec "clarification" (`design/design-review.md`) | Not a deliverable. The 17 Nov lecture says: show the ERD only, with no data dictionary and no normalisation walkthrough. | Wasted effort if submitted. Fold it into a short assumptions list. |
| Base schema | Only one CHECK in the whole database; no secondary indexes. The rules M3 owned (rate-period overlap, service charging) now have no owner. | Medium. |
| Harness | Claude-only (`CLAUDE.md`, no `AGENTS.md`). No one-command test run, no CI, no judge, `status.md` two months stale, generic SQL skills from awesome-copilot. | Blocks the multi-tool goal; teammates on Copilot or Antigravity get no instructions. |

## 2. Target end state

1. **One repo that works for every tool.** `AGENTS.md` is the single source of rules and `CLAUDE.md` is `@AGENTS.md` plus Claude-only notes. Skills live in `.agents/skills/`. A teammate on Copilot, Antigravity, Codex or Cursor gets the same rules, run order and checks.
2. **One command proves it works:** `scripts/verify.sh` (with a `.ps1` twin for Windows) rebuilds the database and runs every `M#_tests.sql`. GitHub Actions runs the same thing in a SQL Server container on every PR, as a required check.
3. **Design that matches the lectures.** A conceptual ERD (W1), an EER fragment (W2), a logical ERD in 3NF, a fan/chasm-trap note, and a one-line justification for each deliberate denormalisation (W10). Nothing else in the design section.
4. **Each member slot ships:** constraint, stored procedure, trigger and T-SQL feature, with tests (one passing and one rejected case each), an optimisation strategy with before/after evidence, and 7 plain queries. Each member can explain every line of their own work.
5. **One group report** in the OneDrive `.docx` master (Markdown drafts imported). Each part is labelled with its owner's name. There is a workload matrix, one reflection per member and APA 7 references.
6. **Judged before hand-in** by a fresh-context judge against the brief's marking scheme, pinned word for word in `docs/rubric.md`, and followed by a demo rehearsal.

## 3. Phases

### Phase 0: decisions (today, with you)
Record answers in `docs/decisions.md` (new). Each entry gives the decision, the evidence and the date. Interpretations of the brief move out of `CLAUDE.md` and into this file.

### Phase 1: harness revamp (can run on autopilot, about 2–3 h, branch `lim/harness`)
1. `AGENTS.md` (new, at most 60 lines). It covers: project in two lines, where to read what, run order, the verify command, branch/PR/ownership rules, SQL and report conventions as links, and "the brief wins over any note". Generic role descriptions (finder, writer, citation checker, judge) so non-Claude tools can follow the same flow by hand.
2. `CLAUDE.md` becomes `@AGENTS.md` plus Claude-only notes: subagent names and models, plugins, and the `attribution` setting in place of the prose rule.
3. Split `docs/HANDOFF.md` into `docs/HANDOFF.md` (current only), `docs/decisions.md` and `GLOSSARY.md`. The glossary holds shared definitions: completed stay, cancellation rate, age bands, no-show, currency.
4. `docs/rubric.md`: the marking scheme copied word for word from the brief, plus the 17 Nov tips as a dated list.
5. Regenerate `brief/ADVBS_Assignment Question.docx.md` from the `.docx` and diff it against the hand-made copy.
6. Skills, all in `.agents/skills/` (see D3 for how Claude Code finds them):
   - `gshg-sql-review`: replaces the two generic awesome-copilot skills. Its checks come from the M1 review fixes and the lecture vocabulary.
   - `member-slot`: how to build one slot, from spec through constraint, procedure, trigger, tests, queries and report section, with the definition of done.
   - `report-section`: house style, the "explain it" rule and the citation slots.
7. Agents (`.claude/agents/`): keep chore, doc-writer and citation-researcher, with refreshed frontmatter (model, effort, tools, skills). Add **judge**, a pinned model that works in a fresh context and grades only against `docs/rubric.md` without editing. Add **sql-tester**, which runs verify and reports. Reviewer and judge stay separate roles.
8. `scripts/verify.sh` and `verify.ps1`, plus `.github/workflows/verify.yml` (an mssql 2022 service container that runs the scripts in order and fails on any `FAIL`).
9. `.claude/settings.json`: deny reading `.env`, set attribution off, and pre-allow the read-only commands we use often.
10. Planning flow (Pocock style, kept small): one GitHub issue per member slot, created with `to-tickets`. Each issue lists `Touches:` files, acceptance tests and `Blocked by:`. A `HANDOFF.md` is rewritten at the end of every orchestrator session.

### Phase 2: design revamp (after D5–D8, about half a day, branch `lim/design-v2`)
1. Conceptual ERD in Mermaid: entities and M:N relationships only (W1:197).
2. EER fragment: disjoint, mandatory reservation outcome (Completed, Cancelled, No-show) per D6; guest age category if useful.
3. Logical ERD: fix optionality against the DDL; dashed lines for non-identifying relationships; add `STAY.hotel_id` with a one-line denormalisation note.
4. Model the brief's missing rules: additional charges, discounts, and the child/infant rate (`child_rate_pct` is currently unused). Define one outstanding-balance formula that includes cancellation and no-show fees.
5. Integrity: a composite FK so a service can only be charged to a room on its own reservation; base CHECKs (dates, money ≥ 0, ranges); give the orphaned M3 rules to an owner (D4).
6. Connection-trap note covering the chasm trap at STAY→ROOM and how the design avoids it.
7. Update `sql/01_tables.sql` and `02_data.sql`. Seed data uses fixed dates and an as-of date, so results reproduce. Add enough rows to show a before/after difference for optimisation.
8. Re-run M1 and the merged v2 fixes against the new base, so all M1 tests pass.

### Phase 3: member slots (18–30 Dec, parallel)
1. For each slot (M2, M4, M5): a spec (`to-spec`), then tickets, then a starter test file with the acceptance tests written first.
2. The owner builds on their own branch with any tool. Each PR runs the CI check, then a `gshg-sql-review` pass, then a judge pass on that slot.
3. Fallback per D2: if a slot has no commit by the cut-off date, Lim (with Claude) drafts it and the owner must still learn and explain it.
4. Optimisation (W10): each member gives one distinct strategy, implemented with evidence (execution plan or timing on enough rows). Confirm what "separate database" means (D11).

### Phase 4: report (from 24 Dec)
1. The OneDrive `.docx` is the master (D9). Lim's sections are drafted as `report/*.md` and imported. Members write in the master directly; doc-writer may draft for them.
2. Design section: the conceptual ERD, the EER fragment, the logical ERD, short assumptions, and denormalisation lines. Nothing else.
3. Trim M1 from about 7.5k words; replace the 12 screenshot placeholders with SSMS screenshots taken on Windows from the fixed as-of data.
4. Workload matrix, reflections (one per member, each in its owner's own words) and APA 7 references through citation-researcher.

### Phase 5: judge and demo (31 Dec – 2 Jan)
1. A full judge run against `docs/rubric.md`; fix the top items; then a second judge run.
2. Viva sheet per member: "explain your trigger, procedure and queries" with the likely questions. Rehearse the demo script once per member.
3. Hand in on 10 Jan.

## 4. What I can do on autopilot tonight (until 14:59), needing no further input
- All of Phase 1 on branch `lim/harness`, opened as a PR for you to review. Nothing is merged.
- Regenerate the brief and produce the diff.
- Run M1 v2 against SQL Server, if you start Docker Desktop before you leave. Without Docker I can only write the CI workflow, and GitHub Actions runs it on push.
- Draft the Phase 2 ERD options as Mermaid in `docs/plans/erd-v2-options.md` for you to choose from. I won't touch the schema.
- Draft per-slot specs and tickets for M2, M4 and M5 as local files. Issues stay unposted until you approve (D10).
- Stop at 14:59. Leave a `HANDOFF.md` and a "decisions made without you" log.

## 5. Risks
- Teammates still have no code with 16 days left. This is the deciding risk; D2 handles it.
- The base schema change in Phase 2 invalidates M1 test evidence. That is why it is a separate branch with CI.
- "Zero marks if you can't explain it": everything Claude drafts for a member needs a viva sheet, and the member must rehearse it.
- Windows teammates: symlinks in git and `.sh` scripts. That is why there are `.ps1` twins and why D3 matters.

## 6. Sources
Brief `brief/ADVBS_Assignment Question.docx.md:56-68` (weights and requirements); lectures W1, W2 and W10; 17 Nov lecture tips; audits listed at the top.

## 7. Decisions (18 Dec, Lim)
| # | Decision |
|---|---|
| D1 | Hand-in is 10 Jan 2027 (confirmed 18 Dec). Schedule: slots done and demo-ready by 2–3 Jan, report by 6 Jan, judge and rehearsal 7–9 Jan. |
| D2 | Hybrid: each owner builds their own slot from a spec and starter tests. The fallback cut-off is **29 Dec**: no commit by then means Lim (with Claude) drafts it and the owner learns it from a viva sheet. |
| D3 | Skills live in `.agents/skills`. A script copies them into `.claude/skills` and CI fails if the copies differ. No symlinks. |
| D4 | The orphaned M3 rules (rate-period overlap, service charging) go into the base script, owned by Lim as group work. |
| D5 | ERD revamp: moderate (Phase 2 as written). |
| D6 | Outcome is an EER disjoint subtype: CANCELLATION or NO_SHOW, with status `NoShow` kept distinct from `Cancelled`. |
| D7 | `design/design-review.md` is not submitted. Its assumptions become a short list in report 1.3; the rest is kept as internal notes. |
| D8 | M1 v2 branch: run it, port the proven fixes onto the new base, keep the judge notes, then close the branch. |
| D9 | The OneDrive `.docx` is the master. Lim's own sections are drafted in Markdown and then imported. `report/` holds Markdown drafts only, not a build pipeline. |
| D10 | Issue drafts are written locally in `docs/plans/tickets/`. Lim posts them. |
| D11 | Meaning of "separate database" for optimisation: open. Check it against the recordings (Phase 0b). |
| D12 | Each slot adds one T-SQL function as well as its procedure. |

## 8. Phase 0b: base material from the course (added at Lim's request)
The APU slides, labs, tutorials and lecture recordings in OneDrive `SCHOOL/Degree/Y3/SEM 2/ADVBS/` are the reference standard. Steps:
1. Extract text from the labs (1–10 plus extras, `lab7.sql`, `lab8.sql`, the DreamHome DB) and the tutorials (ERD, EER 1–2, transactions, grant/revoke) into `lectures/labs/` and `lectures/tutorials/`. Note the notation and the SQL idioms the lecturer uses.
2. Re-read the image-only slides (W1, W2 and W10 especially) from the `.pptx` for ERD notation, EER and denormalisation patterns.
3. Transcribe the 10 lecture recordings (24 Sep to 9 Dec) and the 17 Nov tips audio. Pull out every assignment tip, with timestamps, into `docs/lecture-tips.md`. This needs a local whisper setup (Lim to approve).
4. Diff the OneDrive `ADVBS_Assignment Question.docx.md` against `brief/ADVBS_Assignment Question.docx.md`.
5. Write `docs/rubric.md` from all of the above. The judge and every slot spec cite it.
