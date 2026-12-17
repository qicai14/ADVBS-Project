# SQL conventions

- T-SQL only: `TOP`/`OFFSET FETCH` not `LIMIT`, `IDENTITY` not `AUTO_INCREMENT`, `GETDATE()`, `DATEDIFF`, `GROUP BY ROLLUP(...)`.
- Table and column names match `design/erd.md` exactly (UPPER_SNAKE tables, lower_snake columns).
- Name objects: `PK_TABLE`, `FK_CHILD_PARENT`, `CK_TABLE_rule`, `usp_Verb`, `trg_Table_Rule`, `fn_Name`.
- Every member's constraint, procedure and trigger starts with a comment: owner slot (M1–M5) and the business rule it enforces.
- Scripts must run unchanged in SSMS (team, Windows) and VS Code + MSSQL extension against SQL Server in Docker (Mac): no file paths in `CREATE DATABASE`, no SQLCMD-mode commands, batches split with `GO`.
- Lowest SQL Server version in the team: TBD. Until confirmed, avoid 2022+ functions (`GREATEST`, `LEAST`, `DATETRUNC`, `GENERATE_SERIES`).
- Run order: `sql/01_tables.sql` (rebuilds the database from scratch), `sql/02_data.sql`, then the optimisation database (D13): `sql/opt/00_create_opt_db.sql` (copies the fresh base to `GSHG_OPT`), `sql/opt/01_volume_data.sql` and each `M#_optimisation.sql` (all `USE GSHG_OPT`); then `M1_*/M1_objects.sql` (it adds `STAY.hotel_id`), the other members' `M#_objects.sql`, `sql/04_base_tests.sql` and every `M#_tests.sql`; queries run by hand after that. `scripts/verify.sh` (or `verify.ps1`) runs exactly this and is the pass/fail check.
- Starter tests written before the objects exist are named `M#_tests.todo.sql`: verify runs only `*_tests.sql`, so they cannot turn CI red. The owner renames the file to `M#_tests.sql` in the PR that adds the objects.
- Shared rules: an active stay's reservation is not `Cancelled` and not `NoShow` (`status NOT IN (N'Cancelled', N'NoShow')`). Date-sensitive queries declare `@as_of DATE = '2026-10-19'` (the test data's "today") instead of calling `GETDATE()`.
- Cancelling or recording a no-show: set `RESERVATION.status` first, then insert the CANCELLATION / NO_SHOW row (the subtype FK checks the status).
- Tests print one line per test starting `PASS n` or `FAIL n` (see `M1_tests.sql`); verify fails on any `FAIL`, any error of severity 11+, or a tests file with no `PASS`. Each object gets at least one passing case and one rejected case.
- Each slot: two or more constraints, one stored procedure, one function (`fn_`, D12) and one trigger; a trigger that rejects a change runs `ROLLBACK TRANSACTION` first, then raises the error, so the rollback still runs when the caller uses TRY/CATCH (M1 review fix `9b77f8a`).
- Member scripts are rerunnable: `CREATE OR ALTER` for procedures, functions and triggers; `DROP CONSTRAINT IF EXISTS` before adding a constraint.
- Tests that insert or change data run inside `BEGIN TRAN … ROLLBACK` so the shared test data stays the same.
- ASCII only in `.sql` files (SSMS may misread other characters); verify checks this.
- Triggers handle multi-row `inserted`/`deleted` sets (no scalar variable from `inserted`).
- Money in query output is labelled RM (e.g. `AS [Total (RM)]`).
