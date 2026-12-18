# Group sections: assumptions and database design (draft)

Owner: group, compiled by Lim Qi Cai (M1). Markdown draft for import into the OneDrive master report; numbering follows the scaffold `.docx`. Source: `design/erd.md` (v2), `sql/01_tables.sql`, `M1_Reservations_Availability/M1_objects.sql`.

Import notes for the master (not report text):

- 1.3 replaces the scaffold placeholder.
- 2.1 and 2.3 carry the figures. The scaffold's 2.2 Entity Descriptions is dropped, because the lecturer asked for ERD figures only, with no data dictionary or attribute tables. Open for Lim: delete the 2.2 heading and renumber (which changes the 2.5.x and 2.6.x numbers the member sections cite), or keep the numbers and leave a gap.
- 2.4 replaces the scaffold text, which still names `STAY.category_id` from the October design. The 3NF walkthrough is left out on purpose (lecturer: show a normalised ERD, not the steps).
- Figure 4 (the SSMS diagram) belongs in 3.1 Table Creation and Referential Integrity.
- The scaffold still lists M3 in the cover table, 2.5.3, 2.6.3 and 3.6.3. M3 was dropped with the lecturer's agreement, so remove those rows.

## 1.3 Assumptions

1. The reference date ("today") of the test data is 19 October 2026. Date-sensitive queries take it as the parameter `@as_of`, so results reproduce.
2. All money is in Malaysian ringgit (RM), the group's reporting currency; `currency_code` keeps the ISO code MYR.
3. An active stay is one whose reservation is neither Cancelled nor NoShow. Only active stays, Pending included, hold a room.
4. A no-show has its own status, NoShow, and a NO_SHOW row. It is not a cancellation.
5. The nightly rate is per room and covers occupants aged 12 or over. A child aged 2 to 11 on the check-in date adds `child_rate_pct` of the night's rate; an infant under 2 adds nothing.
6. A guest aged 12 to 17 is neither an adult (18 and over) nor a child, so cannot be the adult a room needs and pays no child supplement.
7. Ages are not stored but worked out from `GUEST.dob` on the date that matters.
8. Outstanding balance = bill total (rooms + services + extra items + additional charges - discounts; 0 before check-out) + cancellation charge + no-show charge - payments + refunds. A negative balance is a deposit held.
9. `noshow_charge_pct` is a percentage of the reservation's booked room charge.
10. Open maintenance whose expected end date has passed keeps the room out of service until an actual end date is recorded.
11. A guest is checked in only to an assigned room, and a booking covers at least one full night.

## 2.1 Entity Relationship Diagram

The ERDs use crow's foot notation, read in both directions: a ring is zero, a bar is one and a crow's foot is many.

[FIGURE: `design/erd-v2-1-conceptual.svg`]

*Figure 1: Conceptual ERD for GSHG (entities and named relationships). Each of the five many-to-many relationships is drawn through its bridge entity: STAY_OCCUPANT (guest and stay), STAY_NIGHT (stay and room rate), STAY_EXTRA (stay and extra item), RESERVATION_SERVICE (reservation and service) and RESERVATION_DISCOUNT (reservation and discount). A STAY is one room booked under a reservation. Caveat: in the logical ERD, STAY_NIGHT stores the rate charged per night and has no foreign key to ROOM_RATE, because the price must survive a later rate change.*

[FIGURE: `design/erd-v2-2-eer-outcome.svg`]

*Figure 2: EER fragment for the reservation outcome. CANCELLATION and NO_SHOW are subtypes of RESERVATION. The specialisation is disjoint (d), because a reservation ends as a cancellation or a no-show, never both, and partial (single line), because Pending, Confirmed, Checked In and Checked Out reservations belong to neither subtype. `RESERVATION.status` is the discriminator.*

Each subtype's primary key is also a foreign key to `RESERVATION (reservation_id, status)` with a fixed status, so a subtype row can exist only while the reservation has the matching status (Connolly & Begg, 2015).

## 2.3 Logical Design

[FIGURE: `design/erd-v2-3-logical.svg`]

*Figure 3: Logical ERD for GSHG (24 tables, SQL Server types; PK, FK and UK keys). Solid lines are identifying relationships, dashed lines non-identifying. A nullable foreign key shows "zero or one" on the parent side.*

[FIGURE: SSMS database diagram of `GSHG`, all tables (Database Diagrams > New Database Diagram), labelled with the date of the build. Place in 3.1.]

*Figure 4: SSMS database diagram of the implemented GSHG database.*

Every foreign key states its ON DELETE and ON UPDATE action. ON UPDATE is NO ACTION throughout, because every key is an IDENTITY surrogate that never changes. ON DELETE CASCADE is used only where the child is part of its parent: a reservation's stays, services and discounts, a stay's nights, occupants and extras, and a rate plan's rates. Everything else is NO ACTION, which protects money, history (BILL, PAYMENT, CANCELLATION, NO_SHOW, RESERVATION_CHANGE) and reference data in use. A pending booking can therefore be deleted with all its rooms in one statement, but a billed, paid, cancelled or no-show booking cannot. The composite foreign keys from RESERVATION_SERVICE and ADDITIONAL_CHARGE to STAY cannot cascade, because SQL Server allows only one cascade path to a table. No foreign key uses SET NULL: a stay must not silently lose its room.

## 2.4 Normalisation and Justified Denormalisation

The design is in third normal form, except where a value is deliberately stored twice:

- `STAY.hotel_id` (M1, Lim Qi Cai) copies `RESERVATION.hotel_id` into STAY. This is the "duplicating foreign key attributes in a 1:* relationship" strategy: queries that filter stays by hotel read STAY without joining RESERVATION, at the cost of a transitive dependency that takes STAY out of strict 3NF (Connolly & Begg, 2015). Two triggers keep the copy equal to the reservation's hotel (section 2.6.1). The column stays in the base database because it is also the direct STAY to HOTEL link against the chasm trap below. Its speed gain is measured in the separate database `GSHG_OPT` (section 3.3).
- The totals on BILL are a snapshot taken at check-out, so an issued bill does not change if a detail row is edited later.

`STAY_NIGHT.rate_charged`, `RESERVATION_SERVICE.charge_amount` and `RESERVATION_DISCOUNT.discount_amount` keep the price at the time of sale. It cannot be recalculated after a rate change, so these columns are not denormalisation.

The other members' optimisation strategies (section 2.5) are built only in `GSHG_OPT` and leave this design unchanged.

`STAY.room_id` is empty until a room is assigned, so a pending stay cannot reach its hotel or category through ROOM: a chasm trap (Connolly & Begg, 2015). Direct relationships close it. RESERVATION has its own foreign key to HOTEL, STAY has its own to ROOM_CATEGORY (the category requested) and to HOTEL (`STAY.hotel_id`), and RESERVATION_SERVICE and ADDITIONAL_CHARGE link straight to RESERVATION for charges that belong to no room. ROOM and RESERVATION both hang off HOTEL, a fan trap if a reservation's room were looked up through HOTEL (Connolly & Begg, 2015). Queries follow RESERVATION to STAY to ROOM instead, and occupants come only from STAY_OCCUPANT, never from the booker.

## References

Connolly, T., & Begg, C. (2015). *Database systems: A practical approach to design, implementation, and management* (6th ed.). Pearson.
