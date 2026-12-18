# Course base material

Text of the APU CT004-3-3 slides, labs and tutorials. The team's design and SQL must follow what is taught here.

## Index
- `W0`-`W11 *.md`: slide text (`.pptx` alongside). Diagram-only slides carry an added "Diagram description" note (W1, W2, W4, W6, W8, W9, W10); W3 and W11 screenshot slides are still image-only, open the `.pptx`.
- `labs/Lab_Exercise_1..10.md`, `7a`, `8a`: lab sheets (1 SELECT, 2 joins, 3 constraints, 4-5 SPs, 6-7 triggers, 8 security, 9 vertical partition, 10 clustered index). `labs/*.sql` are the lecturer's scripts (`01-DreamHomeDB.sql`, `lab7.sql`, `lab8.sql`). `labs/Dream_Home_Database.md` is the case schema. Images in `labs/img/`.
- `tutorials/`: `Exercise_-_ERD`, `Enhanced_Entity_Relationship_Diagram_1/2` (EER), transaction exercise and answer, grant/revoke.

## Lecturer conventions
- ERD notation: Chen vs crow's foot (W1 s29-30); the EER/supertype hierarchy uses crow's foot boxes, a d/o circle (disjoint/overlapping), double line = total, single = partial, subtype PK = PK,FK1 to the supertype, discriminator attribute (W2 s20-29).
- Cardinality is written as optionality plus multiplicity (1..1, 0..*, 1..*, 0..1) and read both ways (W2 s10, W10 s7); resolve fan and chasm traps by restructuring (W2 s9-15).
- Naming: camelCase columns (branchNo, staffNo, propertyNo), PascalCase tables (PropertyForRent), `VARCHAR(4)` codes, `PRIMARY KEY` inline (`labs/01-DreamHomeDB.sql`).
- Constraints: named `CK_`, `ALTER TABLE ... ADD CONSTRAINT`, `CHECK (x IN (...))`, DEFAULT, FK with `ON DELETE/UPDATE CASCADE | SET NULL | SET DEFAULT` (`labs/Lab_Exercise_3.md`).
- SPs: `CREATE PROC name @p type ... AS`, `IF EXISTS (...) BEGIN UPDATE ... ELSE INSERT END` (upsert), OUTPUT parameters, `PRINT` messages, `SET NOCOUNT ON`, `EXEC` (`labs/Lab_Exercise_4.md`, `Lab_Exercise_5.md`, `Lab_Exercise_10.md`).
- Triggers: `AFTER INSERT/UPDATE/DELETE`, test `IF EXISTS (SELECT 1 FROM inserted WHERE ...)`, `PRINT`/`RAISERROR(msg,16,10)` then `ROLLBACK [TRANSACTION]`; `INSTEAD OF` to block deletes; audit table with `ActionType` 'I'/'D' fed from inserted/deleted; `DROP TRIGGER IF EXISTS` before create (`labs/lab7.sql`, `Lab_Exercise_6.md`, W6).
- Transactions: `BEGIN TRAN` appears in `Lab_Exercise_9.md`; concepts (ACID, locking, 2PL, log and checkpoint, recovery) in W9 and the transaction tutorial. TRY/CATCH is not taught in the labs or slides.
- Security: `CREATE LOGIN`/`CREATE USER`, `GRANT/REVOKE` (including column-level `UPDATE (cols)`), roles via `sp_addrole`/`sp_addrolemember` (`labs/lab8.sql`, W8).
- Optimisation = W10 denormalisation: combine 1:1, duplicate non-key attributes (lookup table), duplicate FKs, repeating groups, horizontal/vertical partitioning; plus `CREATE CLUSTERED INDEX` with `SET STATISTICS IO/TIME ON` to compare logical reads (`labs/Lab_Exercise_9.md`, `Lab_Exercise_10.md`, W10).
- Not taught in labs: ROLLUP/CUBE and window functions (the brief requires ROLLUP/CUBE; W11 covers the cube concept only), so state the T-SQL syntax source in the report.
