# Strict review, 18 Dec 2026 (four parallel reviewers)

Full reports are in `docs/plans/strict-review/`: viva examiner, requirement traceability, SQL attacker, M2 spec dry run.

## Ranked findings
| # | Finding | Severity | Where | Fix |
|---|---|---|---|---|
| 1 | M2/M4/M5 have no code yet: 21 of 28 queries unwritten; workload matrix, teammates' reflections and every report screenshot missing | Critical (group grade) | review-trace | Members build by 29 Dec (D2); Lim posts the issues |
| 2 | "Active" stay is defined two ways (spec 2.4: Pending/Confirmed/Checked In; GLOSSARY: not Cancelled/NoShow). Following the spec, query x returns 4 stays, not 8, and xii returns none | High | review-dryrun 1 | Use one definition (GLOSSARY) in every spec |
| 3 | `M1_viva.md:25` snippet 4 says CATCH rolls back; it is the trigger | High (viva) | review-viva | Correct the answer |
| 4 | `fn_AvailableRooms` checks dates while the overlap trigger checks times, so a late check-out or early check-in shows a room as free and the booking then fails | Medium | review-attack B1 | Compare times in the function, or document it as a rule |
| 5 | With READ_COMMITTED_SNAPSHOT on, two sessions can double-book a room (check-then-insert race) | Medium (viva) | review-attack B2 | Rehearse the answer: default isolation is safe; UPDLOCK/SERIALIZABLE would fix it |
| 6 | README step 4: a plain rename fails because the `M2_tests.sql` stub already exists | Medium | review-dryrun 2 | Say `git mv -f` |
| 7 | The M2 issue names a different W10 technique from the spec; GLOSSARY age bands contradict the spec's Infant/Child/Teen; README branch steps contradict each other | Medium | review-dryrun 3–5 | Align the wording |
| 8 | Viva topics with no answer: 64-row night generator vs the 60-night cap, `@@ROWCOUNT` vs `inserted`, nested triggers, deadlocks, composite-FK cascade alternative, an audit log of rejected bookings; the AFTER vs INSTEAD OF argument is weak | Medium (viva) | review-viva top 10 | Add these to `M1_viva.md` |
| 9 | 60-night, category and accessibility rules live only in the procedure; maintenance clash unenforced until M5's trigger exists | Low | review-attack B3–B8 | Say so in the report's limitations |
| 10 | The 10 Jan hand-in has no written source (the brief says 3 Jan) | Low | review-trace | Lim keeps the lecturer's confirmation in writing |

M1 traceability: 15 of 15 done. M2, M4, M5: about 12 specced only and 3 missing each. Group: 9 done, 13 partial, 2 missing.
