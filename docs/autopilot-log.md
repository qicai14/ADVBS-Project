# Autopilot log (17-19 Dec 2026)

Moved into the repo on 19 Dec (phase 3, task A) from `~/Projects/ADVBS/autopilot-log.md`, unchanged below the rule. Later decisions taken without Cai are logged in `docs/decisions.md` (section "Taken without Cai").

---

# Autopilot 18 Dec 2026: decisions made without Lim

- 01:03 Installed whisper-cpp (Homebrew) and ggml-small.en (Hugging Face, SHA-1 db8a495a… matches the published value). Transcripts go to `~/Projects/ADVBS/transcripts/`, outside the repo, because lecture content is copyrighted.
- 01:07 Naming: the lecturer's labs use PascalCase tables and camelCase columns, while our schema does not. I kept the current names, because a rename touches all of M1. Design v2 lists what a rename would touch (`docs/plans/naming-convention-note.md`). **Lim decides.**
- 01:07 Phase 2 runs on its own SQL Server container (port 14334) so it doesn't clash with the harness agent's compose server.
- Branches: `lim/revamp-plan`, `lim/course-materials`, `lim/harness` (PR), `lim/design-v2` (PR). Nothing has been merged.
- 01:11 Harness PR #9 is open (CI green, local verify 16/16 on M1). Open items for Lim: (1) the doc-writer model (Opus, vs Sonnet in your workflow); (2) make `verify / sql` and `verify / skills-sync` required checks after merge; (3) `verify.ps1` is untested on a real Windows SSMS install; (4) the CI SA password is a throwaway written in the workflow.

## Queue (orchestrator: resume here after compaction or a reset)
1. Wait for the design v2 agent: branch `lim/design-v2`, PR to main. Then review its PR body and log its open questions.
2. Transcription runs in the background (`/private/tmp/claude-501/s/596456133265/scratchpad/transcribe.sh`, output in `~/Projects/ADVBS/transcripts/`). It skips finished files, so rerun it if it died. Once it's done, a Sonnet agent mines the assignment tips (with timestamps) into `docs/lecture-tips.md` and fills the "Lecture recording tips" section of `docs/rubric.md` on a branch from `lim/harness`, then pushes to PR #9.
3. After design v2: draft the M2, M4 and M5 slot specs, starter tests and issue drafts in `docs/plans/tickets/` on branch `lim/slot-specs`. Do not post them.
4. Judge pass (the judge agent against `docs/rubric.md`) on the PRs. Fix the top items on their branches.
5. 14:40: wrap up and write `docs/HANDOFF.md`. Stop by 14:59, when the weekly limit resets at 15:00.
Resume nudges are scheduled for 05:21, 10:23 and 14:40 (`resume-*-d2ac61`).
- 01:40 Design v2 PR #10 is open: M1 passes 21/21, base tests 16/16, query iv logical reads 1,749 → 31. Choices it made on its own:
  - reference date 19 Oct 2026
  - child rate as a view (ages 2–11 pay 50%, infants free)
  - new DISCOUNT and ADDITIONAL_CHARGE tables
  - about 2,000 generated bookings in `03_volume_data.sql`

  Open for Lim: (1) the child-rate reading; (2) M4's strategy, since its "merge 1:1" plan now contradicts D6. The slot spec proposes options and Lim picks. (3) `status.md` still describes the old no-show storage; fix it at merge. (4) M5's balance must include charges and discounts. (5) Naming style.
- Queue item 1 is done. Started item 3 (slot specs) on `lim/slot-specs`, based on design-v2 plus harness.
- 02:00 Slot specs draft PR #11 is open (stacks on #9 and #10; verify OK). Starter tests are in `M#_tests.todo.sql`. Open for Lim:
  - M4 strategy: A, repeating groups (monthly cancellation counts), recommended; B, a combined outcome table; C, a clustered index.
  - Glossary proposals: completed stay = Checked Out with an actual check-out; cancellation rate by creation year; ages 12–17 = Teen.
  - M5 partitioning changes PAYMENT's PK from a member script: OK?

  `03_volume_data` has no cancellations or no-shows, so M4 has no before/after evidence. I am fixing this on `lim/design-v2` (my decision: about 10% cancelled and 3% no-show in the volume data).
- 01:39 Volume data now has 194 Cancelled and 58 NoShow of 1,949 rows; tests pass; only M1 query iii's output changed (refreshed). Merged into lim/slot-specs.
- 02:10 Lecture tips are in `docs/lecture-tips.md` (PR #9).
  **TOP ITEM FOR LIM: the 15 Oct lecture says submit 3 Jan, with presentations in the weeks of 4 and 11 Jan.** "10th of January" appears only in garbled audio. D1 (10 Jan) looks wrong: plan to 3 Jan unless the lecturer confirms otherwise.
  Settled: dropping a slot ("any four of five") was said on 15 Oct, 22 Oct and 24 Nov. Optimisation is simulated in a separate database.
- 02:10 Started fixing the conflicts myself, step by step on the stacked branches:
  - optimisation moves to a separate DB, so the base keeps 10–15 rows per table and the volume data goes only to the opt DB;
  - FK ON DELETE/UPDATE actions, plus at least 2 constraints per member;
  - doc-style rule: code as screenshots plus the SSMS diagram;
  - drop "window functions such as LAG" from the rubric;
  - bridge entities in the conceptual ERD;
  - live-modify drills in the viva sheets;
  - 28 queries;
  - a "why this table exists" list.
  5-hour usage is at 83%, so this may pause until 05:21.
- 02:40 The lecture-tip conflicts are fixed on all three branches.
  - Optimisation DB is GSHG_OPT: M1 logical reads go from 1,721 to 31.
  - FK actions added, with test B8; bridge entities in the conceptual ERD; a "why each table" list.
  - M2 and M4 each have 2 constraints.
  - The M4 recommendation changed to combining 1:1 in GSHG_OPT (Lim to confirm).
  - verify: OK, 8 scripts.

  Still to do: the M1 report has pasted code blocks that need to become SSMS screenshots, and its plan rows need re-checking in SSMS (Windows, Lim). `verify.ps1` is untested.

## Queue update 02:45 (5-hour limit at 98%; paused until the 05:21 resume)
Done: queue items 1–3 and the lecture tips; PR #9 CI is green.
Next on resume:
1. Judge pass: run the judge agent (fresh context, against `docs/rubric.md` plus `docs/lecture-tips.md`) on `wt-specs` (`lim/slot-specs`, which holds all three branches). Grade design 1a–1c and M1 2a–2e, plus harness fitness for teammates (AGENTS.md walkthrough as a Copilot user). Save to `docs/plans/judge-2026-12-18.md` on `lim/slot-specs`.
2. Fix the top judge items on the right branch: harness → `wt-harness`, design/M1 → `wt-design`; then re-merge into `wt-specs`.
3. Re-run verify, then refresh the PR bodies of #9, #10 and #11.
4. 14:40: write `docs/HANDOFF.md` on `lim/slot-specs` (state, open decisions for Lim, review order #9 → #10 → #11). Stop by 14:59.
- 05:45 Judge results (`docs/plans/judge-2026-12-18.md` on `lim/slot-specs`): design about 67%, M1 implementation about 80%, specs M2 4/5, M4 4/5, M5 3/5, harness 3/5. Biggest drag: `M1_report.md` is still v1. Starting the fixes that need no decision: M1 report synced to v2, a second M1 constraint, re-run optimisation evidence (design-v2); `verify.ps1` hardening and date consistency (harness); M5 room-202 date logic and stub headers (slot-specs).
  Needs Lim: the GLOSSARY TODOs, merging #9/#10 and posting the issues, testing on Windows, the SSMS screenshots.
- 05:29 Harness hardening is pushed and PR #9 CI is green. verify.ps1 is rewritten for Windows (sqlcmd detection, SQLEXPRESS, BOM). Hand-in date is the same everywhere.
- 05:31 M1 fixes pushed to design-v2 and merged into slot-specs (verify OK, M1 24 PASS). 2nd constraint CK_STAY_checkin_room; M1 report synced with 18 SSMS screenshot placeholders, 6,700 words; total reads 1,721 to 31 (STAY alone rises 15 to 27 after the change; the report says so).
- 05:33 M5 spec fixed: maintenance block no longer uses GETDATE, so room 202 agrees with M1; Lab 9-style horizontal partitioning in GSHG_OPT; stub headers updated. verify OK. Lim: reword GLOSSARY 'Blocked room'. Next: draft the group design section and the M1 viva sheet + demo script.
- 05:40 report/2-design.md (900 words) and M1_viva.md drafted on slot-specs. The 'batch abort' doubt was checked on the container: the claim is correct (Msg 3609). FK_STAY_HOTEL now has an explicit NO ACTION; verify OK. Citations C11 (connection traps) and C12 (specialisation) to be found next.
- 05:41 Citations: C11 = Connolly & Begg 2015 (pages unverified); C12 = Connolly & Begg plus Bagui & Earp 2022 (DOI verified, coverage unconfirmed). In report/design_citations.json.
- 05:42 docs/HANDOFF.md written on slot-specs; PR #9-#11 descriptions refreshed. Second judge pass started.
- 05:46 Judge pass 2: M1 about 90% (up from 80%); the group about 55% because M2/M4/M5 are not built yet. Applying fixes 3-6 (viva line refs, a wrong FK comment I wrote, CITEs, caption, M4/M2 spec gaps, README/status). Remaining items need Lim: merge PRs, post issues, glossary, Windows run, report assembly.
- 05:49 Pass-2 fixes landed on all branches (verify OK). Merged lim/harness into lim/design-v2 to remove README/sql-conventions conflicts: the stack #9 → #10 → #11 now merges cleanly, and #10 now runs CI.
- 05:49 Autopilot done: the queue is empty and everything left needs Lim. The 10:23 and 14:40 nudges will find nothing to do. Weekly usage is about 92%.
- 10:23 The 10:23 nudge arrived: the queue is still empty and the decisions still wait for Lim, so no work was done.
- 13:36 D1 confirmed by Lim: 10 Jan, slots demo-ready by 3 Jan. Updated on all three branches. I'd committed a merge conflict marker into status.md on slot-specs; caught and fixed in the next commit. Lim says keep sprinting until the reset.
- 13:38 README now has a 'Start here (teammates)' section, plus .github/copilot-instructions.md (PR #9).
- 13:50 Report pieces drafted: report/ASSEMBLY.md and report/1-introduction.md (slot-specs). The stack is propagated #9 → #10 → #11; verify OK; CI green on #9.
- 13:40 Added a CI check that fails on committed conflict markers (on all 3 PRs, green). Orchestrator retro written to ~/Projects/ADVBS/orchestrator-retro.md (for cai-home, not pushed). Sprint ended; stopping before the 15:00 reset.
- 14:32 Strict review: 4 parallel reviewers, results in docs/plans/strict-review-2026-12-18.md. Quick fixes landed (active-stay definition, README git mv -f and branch steps, M2 W10 wording, age bands as a proposal, viva snippet 4). Stack is clean. Autopilot ended.
- 14:33 M1_viva.md section 2b added (seven new answers; AFTER vs INSTEAD OF rewritten). Final stop.
- 14:35 B1 fixed: fn_AvailableRooms now uses the trigger's datetime overlap, plus test 18. Merged into slot-specs. Done.
- 14:36 Final stop. Everything is pushed; nothing is merged.
