# Naming convention: what a rename would touch (for Lim to decide)

Current convention (kept in design v2): UPPER_SNAKE tables (`STAY_NIGHT`), lower_snake columns (`scheduled_checkin`), objects `PK_TABLE`, `FK_CHILD_PARENT`, `CK_TABLE_rule`, `IX_TABLE_cols`, `usp_Verb`, `trg_Table_Rule`, `fn_Name`, `vw_Name` (`docs/sql-conventions.md`).
Lecturer convention (`lectures/README.md`, `labs/01-DreamHomeDB.sql`): PascalCase tables (`PropertyForRent`), camelCase columns (`branchNo`, `staffNo`).

The marking scheme does not mention naming, and the current names are consistent everywhere. A rename is cosmetic; it only pays off if the lecturer is known to mark it.

## What a rename would touch

| Area | Items |
|---|---|
| Tables | 24: HOTEL, ROOM_CATEGORY, ROOM, RATE_PLAN, ROOM_RATE, GUEST, RESERVATION, STAY, STAY_NIGHT, STAY_OCCUPANT, EXTRA_ITEM, STAY_EXTRA, SERVICE_TYPE, SERVICE, RESERVATION_SERVICE, RESERVATION_CHANGE, CANCELLATION, NO_SHOW, DISCOUNT, RESERVATION_DISCOUNT, ADDITIONAL_CHARGE, BILL, PAYMENT, MAINTENANCE |
| Columns | about 80 distinct lower_snake names in `sql/01_tables.sql`, plus `STAY.hotel_id` (M1) |
| Named constraints and indexes | every `PK_`, `FK_`, `UQ_`, `CK_`, `DF_`, `IX_` name embeds a table name (about 90); test scripts match error text on several of them (`CK_STAY_dates`, `FK_NO_SHOW_RESERVATION`, `FK_RESERVATION_SERVICE_STAY`, ...) |
| Views, functions, triggers, types | `vw_StayNightCharge`, `fn_AvailableRooms`, `trg_*` (7), `usp_CreateReservation`, type `dbo.StayRequest` (names already PascalCase after the prefix) |
| SQL scripts | `sql/01_tables.sql`, `02_data.sql`, `04_base_tests.sql`, `opt/00_create_opt_db.sql`, `opt/01_volume_data.sql`; `M1_objects.sql`, `M1_tests.sql`, `M1_queries.sql`; the M2/M4/M5 stubs (comments only so far) |
| Design docs | `design/erd.md` (all four diagrams) and the `design/erd-v2-*.svg` exports; `design/design-review.md` |
| Rules docs | `docs/sql-conventions.md` (the naming rule itself), `docs/HANDOFF.md`, `README.md` |
| Report | `M1_report.md` (SQL listings, table names in prose, result headers), `M1_reflection.md`, the OneDrive `.docx` and every screenshot showing a column header |
| Member work | every M2/M4/M5 branch written before the rename |

## If you decide to rename

Do it once, before M2/M4/M5 write code (by about 22 Dec), on one branch: rename in `01_tables.sql` first, rebuild, then fix every script until `04_base_tests.sql` and `M1_tests.sql` pass, then re-export the ERDs. After members start, leave the names as they are and state the convention in the report.
