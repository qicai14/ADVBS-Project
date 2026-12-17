# SQL conventions

- T-SQL only: `TOP`/`OFFSET FETCH` not `LIMIT`, `IDENTITY` not `AUTO_INCREMENT`, `GETDATE()`, `DATEDIFF`, `GROUP BY ROLLUP(...)`.
- Table and column names match `design/erd.md` exactly (UPPER_SNAKE tables, lower_snake columns).
- Name objects: `PK_TABLE`, `FK_CHILD_PARENT`, `CK_TABLE_rule`, `usp_Verb`, `trg_Table_Rule`, `fn_Name`.
- Every member's constraint, procedure and trigger starts with a comment: owner slot (M1–M5) and the business rule it enforces.
- Scripts must run unchanged in SSMS (team, Windows) and VS Code + MSSQL extension against SQL Server in Docker (Mac): no file paths in `CREATE DATABASE`, no SQLCMD-mode commands, batches split with `GO`.
- Lowest SQL Server version in the team: TBD. Until confirmed, avoid 2022+ functions (`GREATEST`, `LEAST`, `DATETRUNC`, `GENERATE_SERIES`).
- Run order and the pass/fail check: `scripts/verify.sh` (or `verify.ps1`). It runs `sql/01_tables.sql`, `sql/02_data.sql`, `M1_objects.sql` (adds `STAY.hotel_id`), the other `M#_objects.sql`, then every `M#_tests.sql`; queries run by hand after that.
- Tests print one line per test starting `PASS n` or `FAIL n` (see `M1_tests.sql`); verify fails on any `FAIL`, any error of severity 11+, or a tests file with no `PASS`. Each object gets at least one passing case and one rejected case.
- Queries and tests that depend on "today" use a fixed `@as_of` date so results reproduce (`GLOSSARY.md`).
- Each slot: one constraint, one stored procedure, one function (`fn_`, D12) and one trigger; a trigger that rejects a change runs `ROLLBACK TRANSACTION` first, then raises the error, so the rollback still runs when the caller uses TRY/CATCH (M1 review fix `9b77f8a`).
- Member scripts are rerunnable: `CREATE OR ALTER` for procedures, functions and triggers; `DROP CONSTRAINT IF EXISTS` before adding a constraint.
- Tests that insert or change data run inside `BEGIN TRAN … ROLLBACK` so the shared test data stays the same.
- ASCII only in `.sql` files (SSMS may misread other characters); verify checks this.
- Triggers handle multi-row `inserted`/`deleted` sets (no scalar variable from `inserted`).
- Money in query output is labelled RM (e.g. `AS [Total (RM)]`).
