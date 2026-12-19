# Glossary

Shared meanings every member's SQL and report must use. If your slot needs a different meaning, raise it with Lim before coding.

| Term | Meaning | Source |
|---|---|---|
| Active stay | A STAY whose reservation status is not `Cancelled` and not `NoShow`. Only active stays block a room. | O5, D6, `M1_objects.sql` |
| Overlap | Two stays on the same room overlap when `a.checkin < b.checkout AND b.checkin < a.checkout` (half-open: checking out on the day another checks in is fine). | O5 |
| Blocked room (maintenance) | A maintenance job blocks its room from `start_date` up to and including its end date. The end date is `actual_end_date` if set, else `expected_end_date`. A stay or request is rejected when `m.start_date < checkout date` and the end date `>= check-in date`. M1's `fn_AvailableRooms` adds one report rule: with its `@as_of` date, a job with no `actual_end_date` and an `expected_end_date` before `@as_of` is overdue and blocks with no end date. M5's trigger has no clock and does not use that rule. | O5, P6, `M1_objects.sql` (`fn_AvailableRooms`), M5 spec 2.4 |
| Night | One `STAY_NIGHT` row per calendar date from check-in date up to, not including, check-out date; priced from `ROOM_RATE` at booking time. A stay has at least one night. | `M1_objects.sql` |
| Completed stay | A stay whose reservation status is `Checked Out` and which has an `actual_checkout` recorded. Used by M2 query viii and M5 queries xxxii and xxxiv. | P6 |
| Cancellation | A `CANCELLATION` row plus status `Cancelled`. Late if made less than 48 hours before the scheduled check-in; the charge is then the first night's `rate_charged`. | Brief; design-review M4 |
| No-show | Guest did not arrive by the hotel's check-in deadline; charged per the rate plan (`noshow_charge_pct` of the booked room charge). Stored as status `NoShow` plus a `NO_SHOW` row (D6); never counted as a cancellation. | Brief; D6, O7 |
| Cancellation rate | Of the reservations created in the year (any status, no-shows included), the share now `Cancelled`, x 100. Seed 2026: Bangkok 1 of 3 = 33.33%. | P6, M4 spec |
| Age band | Infant: 0-1. Child: 2-11 (an infant is not a child; reduced rate). Teen: 12-17 (not an adult, no supplement). Adult: 18 or over. Age is whole years on the check-in date. The brief names only adult, child and infant; ages 12-17 are `Teen` so every occupant has a category. | Brief, P6, M2 spec |
| Outstanding balance | Bill total (room + services + extra items + additional charges - discounts; 0 before check-out) + cancellation charge + no-show charge - payments + refunds. Negative = deposit held. One formula, shared by M5 (`fn_OutstandingBalance`) and the report. | Brief; `design/erd.md` assumption 8 |
| Money | Malaysian ringgit, shown `RM 1,410.00`; output columns labelled `(RM)`; `currency_code` = `MYR`. | O7 |
| As-of date | Queries that depend on "today" take a fixed `@as_of` date so results reproduce; use `CAST(GETDATE() AS DATE)` only for live use. | D8 (M1 v2) |
