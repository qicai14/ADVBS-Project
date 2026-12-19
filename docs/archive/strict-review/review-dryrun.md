# Dry run as Brosnan (M2), Windows/Copilot newcomer view
Worktree: wt-dryrun (never pushed). Used: README "Start here", AGENTS.md, M2-spec, M2-issue, member-slot skill, GLOSSARY, erd, sql/, scripts/verify.sh.
Result: with the spec alone I wrote constraints, fn, SP, trigger in about 8 minutes; `scripts/verify.sh` = VERIFY OK, all 13 M2 tests PASS first run. Queries viii-xiii prototyped: all return rows, matching the spec's expected values once "active" is read the Glossary way (see #1).

## Issues, ranked

### 1. HIGH - "active" means two different things; queries x/xii/xiii give wrong rows if you follow the spec's hint
- Spec section 2.4 defines active as status Pending/Confirmed/Checked In ("not finished"). GLOSSARY line 7 defines Active stay as NOT Cancelled and NOT NoShow (so Checked Out counts).
- Spec section 3 says for x "active only", xii "and it is active", xiii "active stays only". With the section 2.4 reading: x returns 4 stays (5010, 5020, 5021, 5025) not the expected 8; xii on 2026-03-06 returns NO rows (stays 5003/5004 are Checked Out); xiii returns only room 102 not 201 (stay 5005 is Checked Out). A student following the spec literally sees a "wrong" result and a query that returns nothing, which the lecturer treats as an error.
- Fix, spec section 3 intro, add: "In queries, 'active' is the GLOSSARY definition (`r.status NOT IN (N'Cancelled', N'NoShow')`), so Checked Out stays count. The procedure's list (Pending/Confirmed/Checked In) is a different, stricter rule: call it 'open' there." And rename in 2.4: "the stay's reservation is open (status Pending, Confirmed or Checked In)".

### 2. HIGH - the README rename step fails
- README step 4 and member-slot step 2: "rename M2_tests.todo.sql to M2_tests.sql". `M2_tests.sql` already exists (stub), so `git mv` aborts: "fatal: destination exists". Only spec section 4 hints "git mv it over the stub", and the todo file header gives the plain command, which fails.
- Fix README step 4 and the todo header: `git mv -f M2_Guests_Occupancy/M2_tests.todo.sql M2_Guests_Occupancy/M2_tests.sql` (PowerShell and bash same). Or Lim deletes the stub `M#_tests.sql` for M2/M4/M5 so the plain rename works. Also tell people not to rename before the objects exist (verify then runs the tests against nothing and prints FAIL/errors: I saw `Cannot find ... dbo.fn_AgeCategory`).

### 3. MED - issue and spec name different W10 techniques
- M2-issue.md "What": "denormalisation (W10 duplicating non-key attributes)" and Notes "W10 s11-12". Spec 2.3 explicitly says it is "precompute derived data" (slide 20, Table 18.1), "not slide 11". A Copilot reading the issue will write the wrong justification and fail viva Q5.
- Fix issue line: replace "(W10 duplicating non-key attributes)" with "(W10 precompute derived data, slide 20)" and Notes "W10 s11-12" with "W10 s20 (Table 18.1)".

### 4. MED - GLOSSARY age band row conflicts with the spec
- GLOSSARY line 15: "Child: under 12", "Infant: under 2", 12-17 "TODO". Spec: Infant 0-1, Child 2-11, Teen 12-17 (proposed). By the glossary an infant is also a child; xi ("child and adult") then differs. The TODO is still open, so the student cannot tell if Teen is final.
- Fix GLOSSARY line 15: "Infant 0-1; Child 2-11 (an infant is not a child); Teen 12-17 (not an adult, no supplement); Adult 18+. Age is whole years on the check-in date." and remove the TODO once Lim confirms.

### 5. MED - branch instructions contradict each other
- README step 2: `git switch -c brosnan/m2-slot origin/main` after PRs merge, else off `origin/lim/slot-specs`. "Saving your work" says `git checkout main`, `git checkout -b m2-guests`. Step 7 says `git push -u origin HEAD`. Three different names/bases; the second would miss the specs if PRs are not merged yet.
- Fix: delete the "Saving your work" branch recipe or make it match step 2, and say "if `origin/main` has no `docs/plans/tickets/M2-spec.md`, branch from `origin/lim/slot-specs`".

### 6. MED - no Windows/Copilot path for the Docker-free default and for sqlcmd bugs
- Step 5 only gives `verify.ps1 -Server "localhost\SQLEXPRESS"`. No wording on: SQL Server not installed (only SSMS), Express firewall/TCP, or what to paste to Copilot when VERIFY FAILED. `scripts/verify.sh` writes logs under `$TMPDIR/gshg-verify` (on Windows the ps1 location is not stated).
- Fix: add step 5b: "If it fails, paste the last 30 lines of the output and the failing `M2_*.sql` file name to Copilot, or send them to Lim. Logs: <ps1 log folder>." and state the log folder for verify.ps1.
- verify.ps1 untested here (macOS), so not verified.

### 7. LOW - "does verify run my optimisation file?" is unclear and ordering is surprising
- verify.sh runs `M#_optimisation.sql` BEFORE `M#_objects.sql`, and GSHG_OPT is copied from the base before M2's objects exist. So `fn_AgeCategory` and the CHECKs are NOT in GSHG_OPT; spec 2.3 hints "create the function in GSHG_OPT too" but not why. No `M2_optimisation.sql` exists in the folder (README lists it among "your folder has these files"), and the file is optional for verify, so the first CI is green without it.
- Fix spec 2.3: "verify builds GSHG_OPT before your objects, so GSHG_OPT has no `fn_AgeCategory`: define it again at the top of M2_optimisation.sql (`USE GSHG_OPT`)." And create a stub `M2_optimisation.sql` (or README: "you create this file").

### 8. LOW - test comments differ from the code
- todo Test 12 header says it uses guest 27 "a child with no email" but the code inserts a NEW guest with NULL email, then uses existing guest 27 in stay 5024 (works). Header of Test 5 is right. Fix wording: "inserts a new guest with NULL email; then adds existing child guest 27 to stay 5024".
- Test 10 would also pass if the trigger skipped the adult check on DELETE for a stay that still has another adult; fine but it does not prove "18 on the day" if guest 15 were removed from a stay with another adult. Not harmful (guest 16 is the only remaining person).

### 9. LOW - placeholders
- Stub headers use `Owner: M2 <name> (<TP number>)`; todo file already has "M2 Brosnan". README should say "replace `<name> (<TP number>)` in the header of every M2 file".

### 10. LOW - open items that block "done" but are not flagged to the student
- Spec section 7 open points (completed stay, Teen label) are for Lim, but the student is told queries must be "final". Say "build with the proposed definition; Lim will tell you if it changes". Viii with proposed definition gave 16 guests, guest 1 first with 2: matches the spec.

## What worked
- Test file is excellent: 13/13 pass with a straightforward reading of the spec; message keywords (`maximum occupancy`, `adult`, `not active`, `already`) were enough.
- Query results matched the spec's expected values for ix, xi, viii (also x/xii/xiii after fixing #1).
- Not checked: M2_optimisation.sql (not written, ran out of time), xiv, verify.ps1, the gshg-sql-review skill.
- My own wasted time: none from the repo (one hung command was my typo).
