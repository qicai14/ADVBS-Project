---
name: member-slot
description: Build one GSHG member slot (M2, M4 or M5, or rework M1) end to end - spec, constraint, stored procedure, function, trigger, tests, optimisation strategy, the seven queries, report section and viva sheet. Use when starting, planning or finishing a slot, or checking whether a slot is done.
---

# Build a member slot

A slot is one owner's individual work. Everything here must be explainable by the owner in the demo; the brief gives zero marks for working code the group cannot explain. Inputs: the slot's ticket (`docs/plans/tickets/`), the brief's section for the slot (`brief/ADVBS_Assignment Question.docx.md`), `GLOSSARY.md`, `docs/sql-conventions.md`.

## Steps
1. **Spec.** From the brief, write the rule each object enforces, quoting the brief line. Check every domain term against `GLOSSARY.md`; a missing term goes to Lim before coding. Done when the ticket's acceptance tests name concrete inputs and expected outputs.
2. **Tests first.** The acceptance tests are written before the objects, in the `M1_tests.sql` shape: one block per test, own transaction, always rolled back, prints `PASS n` or `FAIL n`; at least one passing case and one rejected case per object. They live in `M#_tests.todo.sql` (verify skips that name, so CI stays green) and fail until the objects exist; `git mv` it to `M#_tests.sql` in the PR that adds the objects. Specs and starter tests for M2, M4, M5: `docs/plans/tickets/`.
3. **Constraints** in `M#_objects.sql`: at least **two**, each a CHECK, UNIQUE, DEFAULT or FK (with an explicit `ON DELETE`/`ON UPDATE` action and its reason) the base schema lacks, each enforcing a brief rule. The lecturer gives more marks for more than one (29 Oct 0:02).
4. **Stored procedure** (W5): the slot's main business action; validates inputs, owns its transaction, returns a code or `OUTPUT` value.
5. **Function** (D12): one `fn_` scalar or inline table-valued function that a procedure, query or constraint actually uses. Note why a function suits this better than a procedure.
6. **Trigger** (W6): the rule that must hold whatever path changes the data; multi-row safe; rollback then error.
7. **Optimisation strategy** (W10): one technique distinct from the other members (your spec `docs/plans/tickets/M#-spec.md`). Simulate it in the separate optimisation database `GSHG_OPT` (D13; built by `sql/opt/00_create_opt_db.sql` with volume data), never in base `GSHG`: put the DDL in `M#_*/M#_optimisation.sql` (starts `USE GSHG_OPT;`), keep `M#_objects.sql` free of optimisation DDL. Capture before/after evidence on the same frequent query: execution plan or `SET STATISTICS IO, TIME ON` reads. State the trade-off (update cost, redundancy, NULLs).
8. **Queries** in `M#_queries.sql`: the brief's seven (28 for the group, M3 dropped), plain SELECT and JOIN (query 5 ROLLUP or CUBE; window functions allowed, not required), parameters `DECLARE`d at the top, fixed `@as_of` for "today". Run each on base `GSHG`: **every query must return rows** on the demo data, or the lecturer assumes it is wrong (22 Oct 0:48). If one returns nothing, propose a seed-data row to Lim. Screenshot query plus result grid for the report.
9. **Verify.** `scripts/verify.sh` (or `verify.ps1`) exits 0 locally; open the PR; CI green; then a `gshg-sql-review` pass and fix every Blocking finding.
10. **Report section** with the `report-section` skill: functional description of constraint, procedure, function and trigger; the optimisation strategy (design part has no SQL); each query with its result and a line on the approach. Write each section into its file in `report/` (named with your slot, e.g. `2.5.2-M2-optimisation-strategy.md`; order in `report/order.txt`), with screenshots as `{{shot:M#-item|Figure: caption}}` lines.
11. **Viva sheet** `M#_*/M#_viva.md`: for each object and query, what it does, why this approach over the alternative, and three likely marker questions with answers in the owner's words. Add **live-modify drills** (the lecturer may ask for a code change in the demo; 22 Oct 0:18): at least one per object, e.g. "change the threshold from 48 h to 24 h and rerun", "add a column to the result", "make the trigger also block X", with the exact line to change. The owner rehearses it aloud and loads the full script set on their own laptop before the demo.

## Definition of done
- [ ] verify exits 0 in CI with the slot's tests included (not skipped as a stub).
- [ ] Two or more constraints, plus procedure, function and trigger, each have a passing and a rejected test.
- [ ] Optimisation simulated in `GSHG_OPT` with before/after numbers saved; base `GSHG` unchanged.
- [ ] Seven queries run on base data, each returns rows, results captured, none calls a procedure or trigger.
- [ ] `gshg-sql-review`: no Blocking findings.
- [ ] Report section (code as SSMS screenshots) and viva sheet with live-modify drills exist; the owner has rehearsed.

## Gotchas
- Run order: `M1_objects.sql` first (adds `STAY.hotel_id`); your objects may rely on it.
- STAY already has M1 triggers; an AFTER UPDATE trigger on STAY must test `IF UPDATE(your_col)`.
- Seed data rows that your rule would reject belong in your tests (rolled back), never in `sql/02_data.sql`.
- A change you need in a shared table: describe it in the PR for Lim (D4); do not edit `sql/`.
