# Demo runbook (system demo, 20% of the marks)

Skeleton for the group to fill in. Names, times and the slot order are **TODO (group)**. Every member demos their own slot and must explain every line of it (brief: work the presenter cannot explain scores zero).

## Fixed for every run
- Reference date: **2026-10-19**. Every query that depends on "today" takes `@as_of = '2026-10-19'` so the results match the report screenshots.
- Database: base `GSHG` for constraints, procedures, functions, triggers and queries; `GSHG_OPT` only for the optimisation before/after.
- Build order: `sql/01_tables.sql`, `sql/02_data.sql`, then `sql/opt/` and every `M#_optimisation.sql`, then `M1_objects.sql`, the other `M#_objects.sql`, `sql/04_base_tests.sql`, every `M#_tests.sql` (the same order as `scripts/verify.sh`).

## Order and who shows what
| # | Slot | Presenter | What to show (in this order) | Time | Files open |
|---|---|---|---|---|---|
| 0 | Group | TODO | ERD (conceptual, EER outcome, logical) and the database diagram; one line on the dropped M3 slot | TODO | `design/diagrams/export/*.png` |
| 1 | M1 | Lim Qi Cai | constraint (reject then accept), `usp_CreateReservation` (valid multi-room booking; overlap rejected), `fn_AvailableRooms`, `trg_Stay_NoOverlap`, optimisation before/after in `GSHG_OPT`, queries i-vii | TODO | `M1_Reservations_Availability/*.sql` |
| 2 | M2 | Brosnan | TODO from `docs/plans/tickets/M2-spec.md` | TODO | `M2_Guests_Occupancy/*.sql` |
| 3 | M4 | Melvin | TODO from `M4-spec.md` (include `usp_RecordNoShow`) | TODO | `M4_Changes_Cancellations_NoShows/*.sql` |
| 4 | M5 | Shawn | TODO from `M5-spec.md` | TODO | `M5_Billing_Payments_Maintenance/*.sql` |
| 5 | Group | TODO | Questions; live-modify request from the lecturer | TODO | - |

For each object: show the code, run the passing case, run the rejected case, show the table before and after. Each member rehearses the live-modify drills in their `M#_viva.md`.

## Laptop setup (presenting laptop)
- [ ] TODO (group): whose laptop presents; SSMS or VS Code with the MSSQL extension; screen resolution and zoom (results grid readable from the back).
- [ ] Fresh build the night before: `scripts/verify.ps1` (Windows) or `scripts/verify.sh` (Mac) exits 0.
- [ ] Tabs open in the order above, one query window per member; font size 14+; dark/light theme agreed.
- [ ] Notifications off; power connected; HDMI/USB-C adapter tested in the room.

## Fallback if SQL Server fails
1. Restart the service (Windows: `services.msc`, SQL Server (SQLEXPRESS); Mac: `docker start gshg-sql`) and rerun the build script (about 10 s).
2. Second laptop with the same build ready: TODO (group): whose.
3. Last resort: the built report (`build/GSHG-report.docx`) and the screenshots in `report/figures/results/`; explain from the code instead of running it.
