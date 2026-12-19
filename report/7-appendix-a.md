# Appendix A: Full SQL Scripts


The full M1 code is submitted as four files, run after `sql/01_tables.sql` and `sql/02_data.sql`:

- `M1_Reservations_Availability/M1_objects.sql` (GSHG): `CK_STAY_dates`, `CK_STAY_checkin_room`, the `STAY.hotel_id` column with its backfill and sync triggers, the `dbo.StayRequest` type, `usp_CreateReservation`, `trg_Stay_NoOverlap`, `trg_Reservation_NoOverlapOnReactivate` and `fn_AvailableRooms`.
- `M1_Reservations_Availability/M1_tests.sql` (GSHG): the 25 checks summarised in Table 3.4.1.
- `M1_Reservations_Availability/M1_queries.sql` (GSHG): queries i to vii.
- `M1_Reservations_Availability/M1_optimisation.sql` (GSHG_OPT, after `sql/opt/00_create_opt_db.sql` and `sql/opt/01_volume_data.sql`): the before and after measurement in Table 3.3.1.
