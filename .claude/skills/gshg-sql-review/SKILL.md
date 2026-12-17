---
name: gshg-sql-review
description: Review GSHG T-SQL (a member's M#_objects.sql, M#_queries.sql, M#_tests.sql, or sql/ base scripts) before a pull request merges. Use when asked to review, check or critique SQL in this repo, or when a PR touches a .sql file.
---

# GSHG SQL review

Review against the brief, the lectures and this repo's rules, not general best practice: the marker grades lecture vocabulary (W5 procedures, W6 triggers and integrity, W3/W4 queries, W10 optimisation). Read `docs/sql-conventions.md` and `GLOSSARY.md` first, and the slot's ticket or `design/design-review.md` row.

## Steps
1. Run `scripts/verify.sh` (or `verify.ps1`). Quote the summary lines. A red verify is the first finding; keep reviewing anyway.
2. Walk every object in the diff through the checklist below. Done when each checklist item is marked pass, fail (with file:line) or n/a for every object.
3. Report findings as **Blocking** (wrong result, rule not enforced, test missing or loosened, won't run in SSMS) or **Should fix** (naming, comments, explainability). Skip style nits already covered by verify.

## Checklist
**Every object**
- Header comment names the owner slot (M1-M5) and the business rule, quoting the brief where possible.
- Rerunnable: `CREATE OR ALTER`; `DROP CONSTRAINT IF EXISTS` before `ADD CONSTRAINT`.
- Uses the glossary meaning of active stay, overlap, blocked room, no-show, age band, money. A private redefinition is Blocking.

**Constraint**: enforces a brief rule the base schema lacks; named `CK_`/`FK_`/`UQ_`; existing seed data satisfies it (verify proves it).

**Stored procedure (W5)**: input validation with a clear `RAISERROR`/`THROW` message per rule; owns its transaction with `BEGIN TRY ... BEGIN CATCH ... ROLLBACK`; every check that depends on table state sits inside the transaction; `OUTPUT` parameter or return code documented; set-based, no cursor unless justified.

**Function (D12)**: `fn_` prefix; deterministic for the same input; no side effects; used by a procedure, query or constraint, not just defined. The report must say why a function and not a procedure.

**Trigger (W6)**: works on the whole `inserted`/`deleted` set (no scalar variable from `inserted`); rejecting path does `ROLLBACK TRANSACTION` before raising the error; AFTER UPDATE triggers on STAY check `IF UPDATE(col)` for their own columns (M1's `trg_Stay_SyncHotel` also updates STAY); no silent fixes of bad data.

**Tests**: each object has at least one passing case and one rejected case; each test prints `PASS n` / `FAIL n`; every test rolls back; expected values are stated in the comment and asserted, not just "no error"; dates are fixed (2027 dates or `@as_of`), not `GETDATE()`.

**Queries (W3/W4)**: plain SQL only, no procedure or trigger calls (17 Nov tips); answers exactly the brief's wording for that numeral; parameters as `DECLARE`d variables at the top; `ROLLUP`/`CUBE` where the brief says so, with `GROUPING()` labels for subtotal rows; money labelled `(RM)`; "today" via `@as_of`.

**Optimisation (W10)**: one named W10 technique (e.g. duplicating non-key or FK attributes in 1:*, combining 1:1, lookup table, partitioning), distinct from other members; the denormalised column is kept in sync (trigger or procedure); before/after evidence (execution plan or `SET STATISTICS IO` reads) on enough rows to differ.

## Gotchas (from the M1 reviews)
- `RAISERROR` before `ROLLBACK` in a trigger: under the caller's TRY/CATCH the rollback never runs.
- `checkout <= checkin` on DATETIME lets a same-day 14:00-18:00 booking through with zero nights; compare dates.
- `ROW_NUMBER() OVER (ORDER BY (SELECT NULL))` with `TOP` is not deterministic; order by real columns.
- Counting maintenance by job double-counts overlapping jobs on one room; count distinct (room, day).
- `GETDATE()` in queries makes report results unreproducible.
- A check done before `BEGIN TRAN` can be invalidated by a concurrent change; re-check inside.
- sqlcmd defaults `QUOTED_IDENTIFIER OFF`; verify passes `-I` to match SSMS. Filtered indexes and computed columns need it ON.
