# 2. Database Design

## 2.1 Entity Relationship Diagram

The ERDs use crow's foot notation, read in both directions: a ring is zero, a bar is one and a crow's foot is many.

![Figure 1: Conceptual ERD](design/diagrams/export/erd-1-conceptual.png)

*Figure 1: Conceptual ERD for GSHG (entities and named relationships). Each of the five many-to-many relationships is drawn through its bridge entity: STAY_OCCUPANT (guest and stay), STAY_NIGHT (stay and room rate), STAY_EXTRA (stay and extra item), RESERVATION_SERVICE (reservation and service) and RESERVATION_DISCOUNT (reservation and discount). A STAY is one room booked under a reservation. Caveat: in the logical ERD, STAY_NIGHT stores the rate charged per night and has no foreign key to ROOM_RATE, because the price must survive a later rate change.*

![Figure 2: EER fragment, reservation outcome](design/diagrams/export/erd-2-eer-outcome.png)

*Figure 2: EER fragment for the reservation outcome. CANCELLATION and NO_SHOW are subtypes of RESERVATION. The specialisation is disjoint (d), because a reservation ends as a cancellation or a no-show, never both, and partial (single line), because Pending, Confirmed, Checked In and Checked Out reservations belong to neither subtype. `RESERVATION.status` is the discriminator.*

Each subtype's primary key is also a foreign key to `RESERVATION (reservation_id, status)` with a fixed status, so a subtype row can exist only while the reservation has the matching status (Connolly & Begg, 2015).

## 2.2 Entity Descriptions

- **HOTEL**: Four hotels, each with its own rooms, rates, services, stock and check-in deadline.
- **ROOM_CATEGORY**: Categories (Standard, Deluxe, Suite...) are shared by all hotels and requested before a room is known.
- **ROOM**: Each physical room has its own number, capacity, accessibility and maintenance.
- **RATE_PLAN**: Plans (flexible, non-refundable...) carry their own no-show charge % and apply across hotels.
- **ROOM_RATE**: A rate depends on hotel x category x plan x date period, so it cannot be a column of any one of them.
- **GUEST**: Bookers and occupants are the same people; age (from dob) drives child and adult rules.
- **RESERVATION**: One booking with one or more rooms, one booker, one plan and one status.
- **STAY**: One room within a reservation, with its own dates and assigned room ("one or more rooms under a single reservation").
- **STAY_NIGHT**: Bridge STAY-ROOM_RATE: keeps the price charged each night, so a later rate change does not alter old bills.
- **STAY_OCCUPANT**: Bridge GUEST-STAY: who is in each room (occupancy limit, adult rule, child rate).
- **EXTRA_ITEM**: Extra beds and cots have a stock per hotel ("subject to availability").
- **STAY_EXTRA**: Bridge STAY-EXTRA_ITEM: which stay uses how many, checked against stock.
- **SERVICE_TYPE**: Groups services (airport transfer, breakfast, parking, spa) for reporting across hotels.
- **SERVICE**: Each hotel's priced service with its charge basis (per person, room or reservation).
- **RESERVATION_SERVICE**: Bridge RESERVATION-SERVICE: what was ordered, when, how many, at what charge.
- **DISCOUNT**: Named promotions with a type and value, reused across bookings.
- **RESERVATION_DISCOUNT**: Bridge RESERVATION-DISCOUNT: the RM amount given, fixed when applied.
- **ADDITIONAL_CHARGE**: Ad-hoc charges (minibar, laundry) that are not catalogue services but must reach the bill.
- **RESERVATION_CHANGE**: The brief requires changes to dates or category to be tracked with the price difference; a column would keep only the latest.
- **CANCELLATION**: EER subtype: only cancelled bookings have a cancel time and charge (avoids NULL columns on RESERVATION).
- **NO_SHOW**: EER subtype: only no-shows have a recorded time and rate-plan charge.
- **BILL**: The final bill issued at check-out, a snapshot that does not change if detail rows are edited later.
- **PAYMENT**: A booking can be paid in several parts and refunded, so payments are many per reservation.
- **MAINTENANCE**: A room can be out of service many times; each period blocks assignment.

## 2.3 Logical Design


![Figure 3: Logical ERD](design/diagrams/export/erd-3-logical.png)

*Figure 3: Logical ERD for GSHG (24 tables, SQL Server types; PK, FK and UK keys). Solid lines are identifying relationships, dashed lines non-identifying. A nullable foreign key shows "zero or one" on the parent side.*

Every foreign key states its ON DELETE and ON UPDATE action. ON UPDATE is NO ACTION throughout, because every key is an IDENTITY surrogate that never changes. ON DELETE CASCADE is used only where the child is part of its parent: a reservation's stays, services and discounts, a stay's nights, occupants and extras, and a rate plan's rates. Everything else is NO ACTION, which protects money, history (BILL, PAYMENT, CANCELLATION, NO_SHOW, RESERVATION_CHANGE) and reference data in use. A pending booking can therefore be deleted with all its rooms in one statement, but a billed, paid, cancelled or no-show booking cannot. The composite foreign keys from RESERVATION_SERVICE and ADDITIONAL_CHARGE to STAY cannot cascade, because SQL Server allows only one cascade path to a table. No foreign key uses SET NULL: a stay must not silently lose its room.

## 2.4 Normalisation and Justified Denormalisation

The design is in third normal form, except where a value is deliberately stored twice:

- `STAY.hotel_id` (M1, Lim Qi Cai) copies `RESERVATION.hotel_id` into STAY. This is the "duplicating foreign key attributes in a 1:* relationship" strategy: queries that filter stays by hotel read STAY without joining RESERVATION, at the cost of a transitive dependency that takes STAY out of strict 3NF (Connolly & Begg, 2015). Two triggers keep the copy equal to the reservation's hotel (section 2.6.1). The column stays in the base database because it is also the direct STAY to HOTEL link against the chasm trap below. Its speed gain is measured in the separate database `GSHG_OPT` (section 3.3).
- The totals on BILL are a snapshot taken at check-out, so an issued bill does not change if a detail row is edited later.

`STAY_NIGHT.rate_charged`, `RESERVATION_SERVICE.charge_amount` and `RESERVATION_DISCOUNT.discount_amount` keep the price at the time of sale. It cannot be recalculated after a rate change, so these columns are not denormalisation.

The other members' optimisation strategies (section 2.5) are built only in `GSHG_OPT` and leave this design unchanged.

`STAY.room_id` is empty until a room is assigned, so a pending stay cannot reach its hotel or category through ROOM: a chasm trap (Connolly & Begg, 2015). Direct relationships close it. RESERVATION has its own foreign key to HOTEL, STAY has its own to ROOM_CATEGORY (the category requested) and to HOTEL (`STAY.hotel_id`), and RESERVATION_SERVICE and ADDITIONAL_CHARGE link straight to RESERVATION for charges that belong to no room. ROOM and RESERVATION both hang off HOTEL, a fan trap if a reservation's room were looked up through HOTEL (Connolly & Begg, 2015). Queries follow RESERVATION to STAY to ROOM instead, and occupants come only from STAY_OCCUPANT, never from the booker.
