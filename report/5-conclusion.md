# 5. Conclusion

TODO (group): what the database supports, limitations, possible improvements.

### M1 input: limitations and possible improvements


M1's objects support booking one or more rooms in a single atomic call, stop double-booking on every path that writes to STAY, list free rooms through a reusable function, and answer the seven reservation and availability queries. Its known limitations are:

- Overdue open maintenance keeps blocking the room with no end date. Queries i and vii and `fn_AvailableRooms` decide "overdue" against `@as_of`; live use passes today's date, so the same call can give a different answer on a later day.
- `trg_Reservation_NoOverlapOnReactivate` checks only stay overlaps. A clash with maintenance when a cancelled or no-show reservation is re-activated is M5's rule and is not checked by M1.
- Concurrency relies on SQL Server's default locking under READ COMMITTED (READ_COMMITTED_SNAPSHOT is off, the default). Exclusive locks are held until the transaction commits, so a second booking's trigger waits for the first booking's uncommitted STAY row. This was tested with two sessions booking room 102 for overlapping dates: the second booking waited about 6 seconds until the first committed, was then rejected as "already booked", and only one stay was saved. Locking does not prevent deadlocks (Eswaran et al., 1976); when one occurs, SQL Server rolls one of the transactions back.
- `STAY.hotel_id` is nullable (section 2.5.1), so the triggers, not the column definition, guarantee it is filled.
- The procedure accepts at most 60 nights per room. Its night generator builds up to 64 dates, so longer stays would need a larger generator.
