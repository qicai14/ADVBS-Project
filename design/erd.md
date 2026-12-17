# GSHG ERD (v2)

Source of truth for the design. `sql/01_tables.sql` implements section 3 exactly, except STAY.hotel_id, which `M1_objects.sql` adds (copy of RESERVATION.hotel_id, kept in sync by triggers); if the two disagree, fix one of them.
Export for the report: paste a block into https://mermaid.live, or run `npx -y @mermaid-js/mermaid-cli -i erd.md -o erd.svg`.
SVG exports of the four figures: `design/erd-v2-*.svg` (regenerate after any edit). The October v1 exports are in `design/legacy/`.

Lecture basis:
- W1 (ERD recap): entities and named relationships first, crow's foot (Information Engineering) notation (s19, s30); M:N relationships shown in the conceptual ERD and decomposed into link entities in the next diagram (s21-24).
- W2 (Advanced data modelling): fan and chasm traps (s6-15); EER supertype/subtype with a d/o circle, single line = partial, double line = total, subtype PK = PK,FK to the supertype, subtype discriminator (s17-29).
- W10 (Optimisation): every deliberate denormalisation is named and justified (s5-6, s20).
- Cardinality is read both ways as optionality + multiplicity: `|o` / `||` = zero or one / exactly one, `o{` / `|{` = zero or many / one or many (W1 s30, W2 s10).

## 1. Conceptual ERD (entities and relationships)

Entities and relationships only, no attributes. Three-way pricing (hotel x category x date) is held in ROOM_RATE. Every M:N relationship is drawn through its bridge (associative) entity, which sits in the middle and is on the many side of both lines: the lecturer called bare M:N lines "fine but not good" (24 Sep 1:13-1:16). Bridge entities are marked "(bridge)" in the table below the figure.

```mermaid
erDiagram
    HOTEL ||--o{ ROOM : has
    ROOM_CATEGORY ||--o{ ROOM : classifies
    HOTEL ||--o{ ROOM_RATE : sets
    ROOM_CATEGORY ||--o{ ROOM_RATE : "is priced by"
    RATE_PLAN ||--o{ ROOM_RATE : "applies to"
    GUEST ||--o{ RESERVATION : books
    HOTEL ||--o{ RESERVATION : receives
    RATE_PLAN ||--o{ RESERVATION : "prices"
    RESERVATION ||--|{ STAY : "reserves rooms as"
    ROOM_CATEGORY ||--o{ STAY : "is requested by"
    ROOM |o--o{ STAY : "is assigned to"
    STAY ||--|{ STAY_NIGHT : "is priced per"
    ROOM_RATE ||--o{ STAY_NIGHT : "prices"
    STAY ||--o{ STAY_OCCUPANT : houses
    GUEST ||--o{ STAY_OCCUPANT : "stays as"
    HOTEL ||--o{ EXTRA_ITEM : stocks
    STAY ||--o{ STAY_EXTRA : adds
    EXTRA_ITEM ||--o{ STAY_EXTRA : "is used in"
    SERVICE_TYPE ||--o{ SERVICE : categorises
    HOTEL ||--o{ SERVICE : offers
    RESERVATION ||--o{ RESERVATION_SERVICE : orders
    SERVICE ||--o{ RESERVATION_SERVICE : "is ordered in"
    RESERVATION ||--o{ RESERVATION_DISCOUNT : receives
    DISCOUNT ||--o{ RESERVATION_DISCOUNT : "is given in"
    RESERVATION ||--o{ ADDITIONAL_CHARGE : incurs
    STAY ||--o{ RESERVATION_CHANGE : "is changed by"
    RESERVATION ||--o| CANCELLATION : "ends as"
    RESERVATION ||--o| NO_SHOW : "ends as"
    RESERVATION ||--o| BILL : "is billed by"
    RESERVATION ||--o{ PAYMENT : "is paid by"
    ROOM ||--o{ MAINTENANCE : undergoes
```

STAY is one room booked under a reservation ("Guests can book one or more rooms under a single reservation"). The five M:N relationships of the business and the bridge entity that resolves each one (in the logical ERD, STAY_NIGHT records the rate charged per night rather than an FK to ROOM_RATE, because the price must survive a later rate change):

| M:N (business) | Bridge entity | Why it is M:N |
|---|---|---|
| GUEST occupies STAY | STAY_OCCUPANT | A room holds several people; a guest stays many times. |
| STAY priced by ROOM_RATE | STAY_NIGHT | A stay across a rate change uses two rates; a rate prices many stays. One row per night keeps the price charged. |
| STAY uses EXTRA_ITEM | STAY_EXTRA | A room may take a bed and a cot; an item type is used by many stays. |
| RESERVATION orders SERVICE | RESERVATION_SERVICE | Many services per booking; a service is sold to many bookings. |
| RESERVATION receives DISCOUNT | RESERVATION_DISCOUNT | A booking may get several discounts; a discount is given many times. |

## 2. EER fragment: reservation outcome (W2)

A reservation that does not end in a stay ends in exactly one of two ways, each with its own attributes. CANCELLATION and NO_SHOW are subtypes of RESERVATION:

- **Disjoint (d):** a reservation is a cancellation or a no-show, never both. A no-show is not a cancellation (decision D6), so status `NoShow` is kept apart from `Cancelled`.
- **Partial (single line):** Pending, Confirmed, Checked In and Checked Out reservations belong to no subtype.
- **Discriminator:** `RESERVATION.status` ('Cancelled' to CANCELLATION, 'NoShow' to NO_SHOW).
- **Keys:** each subtype's PK is the supertype's PK, also an FK (PK,FK1), so the relationship is 1:1 (W2 s22).

Figure 2a: EER notation as in the lecture (Mermaid `erDiagram` cannot draw the subtype circle, so this is a flowchart):

```mermaid
flowchart TB
    R["<b>RESERVATION</b><br/>PK reservation_id<br/>FK1 hotel_id<br/>FK2 booker_id<br/>FK3 rate_plan_id<br/>status (subtype discriminator)<br/>created_at"]
    D(("d"))
    C["<b>CANCELLATION</b><br/>PK,FK1 reservation_id<br/>cancelled_at<br/>charge_amount"]
    N["<b>NO_SHOW</b><br/>PK,FK1 reservation_id<br/>recorded_at<br/>charge_amount"]
    R --- D
    D ---|"status = 'Cancelled'"| C
    D ---|"status = 'NoShow'"| N
```

The single line between RESERVATION and the `d` circle marks partial completeness; a total specialisation would use a double line.

Figure 2b: the same fragment as crow's foot (each subtype is an optional 1:1 with its supertype):

```mermaid
erDiagram
    RESERVATION ||--o| CANCELLATION : "is a (status = Cancelled)"
    RESERVATION ||--o| NO_SHOW : "is a (status = NoShow)"
    RESERVATION {
        int reservation_id PK
        nvarchar status "discriminator"
    }
    CANCELLATION {
        int reservation_id PK, FK
        datetime2 cancelled_at
        decimal charge_amount
    }
    NO_SHOW {
        int reservation_id PK, FK
        datetime2 recorded_at
        decimal charge_amount
    }
```

How the DDL enforces it: each subtype table has a fixed persisted `status` column ('Cancelled' or 'NoShow') and its FK references `RESERVATION (reservation_id, status)`. A subtype row can exist only while the reservation has the matching status, so one reservation cannot be in both subtypes, and its status cannot change while the subtype row exists.

Other subtypes considered and not used:
- Occupant age category (Adult / Child / Infant): it depends on the date (a guest moves from Child to Adult on a birthday) and has no attributes of its own, so it is derived from `GUEST.dob` instead.
- Payment vs refund: both have the same attributes, so a subtype would add nothing (W2 s17: subtypes exist for unique attributes). `PAYMENT.pay_type` is enough.

## 3. Logical ERD (3NF, SQL Server types)

Keys: PK, FK and UK (unique). Solid lines are identifying relationships (the child's PK contains the parent's key); dashed lines are non-identifying. Optionality matches the DDL: a NOT NULL FK gives `||` on the parent side, a nullable FK gives `|o`. The child side is `o{` unless a rule guarantees at least one child; the two `|{` cases are enforced by `usp_CreateReservation` (M1), which writes a reservation, its stays and all their nights in one transaction.

```mermaid
erDiagram
    HOTEL {
        int hotel_id PK
        nvarchar name
        nvarchar country
        nvarchar city
        char currency_code
        time checkin_deadline "not arrived by then = no-show"
    }
    ROOM_CATEGORY {
        int category_id PK
        nvarchar category_name UK
    }
    ROOM {
        int room_id PK
        int hotel_id FK "UK with room_no"
        int category_id FK
        nvarchar room_no
        tinyint max_occupancy "1-10"
        bit is_accessible
    }
    RATE_PLAN {
        int rate_plan_id PK
        nvarchar plan_name UK
        decimal noshow_charge_pct "0-100"
    }
    ROOM_RATE {
        int rate_id PK
        int hotel_id FK
        int category_id FK
        int rate_plan_id FK
        date start_date
        date end_date "periods may not overlap"
        decimal nightly_rate
        decimal child_rate_pct "0-100"
    }
    GUEST {
        int guest_id PK
        nvarchar full_name
        date dob
        nvarchar email "null for children"
        nvarchar phone
    }
    RESERVATION {
        int reservation_id PK "UK with status"
        int hotel_id FK
        int booker_id FK "GUEST"
        int rate_plan_id FK
        nvarchar status "discriminator"
        datetime2 created_at
    }
    STAY {
        int stay_id PK "UK with reservation_id"
        int reservation_id FK
        int room_id FK "null until assigned"
        int category_id FK "requested category"
        int hotel_id FK "denormalised copy (M1, W10)"
        datetime2 scheduled_checkin
        datetime2 scheduled_checkout
        datetime2 actual_checkin
        datetime2 actual_checkout
        bit accessible_requested
    }
    STAY_NIGHT {
        int stay_id PK, FK
        date night_date PK
        decimal rate_charged "rate when booked"
    }
    STAY_OCCUPANT {
        int stay_id PK, FK
        int guest_id PK, FK
    }
    EXTRA_ITEM {
        int item_id PK
        int hotel_id FK
        nvarchar item_name "Extra bed, Baby cot"
        decimal daily_charge
        int total_stock
    }
    STAY_EXTRA {
        int stay_extra_id PK
        int stay_id FK
        int item_id FK
        int quantity
        decimal charge_amount
    }
    SERVICE_TYPE {
        int service_type_id PK
        nvarchar type_name UK
    }
    SERVICE {
        int service_id PK
        int hotel_id FK
        int service_type_id FK
        nvarchar service_name
        nvarchar charge_basis "Per person, Per room, Per reservation"
        decimal unit_price
    }
    RESERVATION_SERVICE {
        int res_service_id PK
        int reservation_id FK "FK2 with stay_id"
        int service_id FK
        int stay_id FK "null for per-reservation"
        date service_date
        int quantity
        decimal charge_amount "computed by trigger"
    }
    DISCOUNT {
        int discount_id PK
        nvarchar discount_name UK
        nvarchar discount_type "Percent or Amount"
        decimal discount_value
    }
    RESERVATION_DISCOUNT {
        int reservation_id PK, FK
        int discount_id PK, FK
        decimal discount_amount "RM, fixed when applied"
        datetime2 applied_at
    }
    ADDITIONAL_CHARGE {
        int additional_charge_id PK
        int reservation_id FK "FK2 with stay_id"
        int stay_id FK "nullable"
        nvarchar description
        decimal amount
        datetime2 charged_at
    }
    RESERVATION_CHANGE {
        int change_id PK
        int stay_id FK
        int old_category_id FK
        int new_category_id FK
        datetime2 old_checkin
        datetime2 old_checkout
        datetime2 new_checkin
        datetime2 new_checkout
        decimal price_difference
        datetime2 changed_at
    }
    CANCELLATION {
        int reservation_id PK, FK "with status"
        nvarchar status "always Cancelled"
        datetime2 cancelled_at
        decimal charge_amount
    }
    NO_SHOW {
        int reservation_id PK, FK "with status"
        nvarchar status "always NoShow"
        datetime2 recorded_at
        decimal charge_amount
    }
    BILL {
        int bill_id PK
        int reservation_id FK, UK
        decimal room_charge
        decimal service_charge
        decimal extra_charge
        decimal additional_charge
        decimal discount
        datetime2 issued_at
    }
    PAYMENT {
        int payment_id PK
        int reservation_id FK
        decimal amount
        nvarchar method
        nvarchar pay_type "Payment or Refund"
        datetime2 paid_at
    }
    MAINTENANCE {
        int maintenance_id PK
        int room_id FK
        date start_date
        date expected_end_date
        date actual_end_date "null = still open"
        nvarchar reason
    }

    HOTEL ||..o{ ROOM : has
    ROOM_CATEGORY ||..o{ ROOM : classifies
    HOTEL ||..o{ ROOM_RATE : sets
    ROOM_CATEGORY ||..o{ ROOM_RATE : "is priced by"
    RATE_PLAN ||..o{ ROOM_RATE : "applies to"
    GUEST ||..o{ RESERVATION : books
    HOTEL ||..o{ RESERVATION : receives
    RATE_PLAN ||..o{ RESERVATION : prices
    RESERVATION ||..|{ STAY : contains
    ROOM |o..o{ STAY : "is assigned to"
    ROOM_CATEGORY ||..o{ STAY : "is requested by"
    HOTEL |o..o{ STAY : "copied hotel_id"
    STAY ||--|{ STAY_NIGHT : "is priced per"
    STAY ||--o{ STAY_OCCUPANT : houses
    GUEST ||--o{ STAY_OCCUPANT : "stays as"
    HOTEL ||..o{ EXTRA_ITEM : stocks
    STAY ||..o{ STAY_EXTRA : adds
    EXTRA_ITEM ||..o{ STAY_EXTRA : "is used in"
    SERVICE_TYPE ||..o{ SERVICE : categorises
    HOTEL ||..o{ SERVICE : offers
    RESERVATION ||..o{ RESERVATION_SERVICE : orders
    SERVICE ||..o{ RESERVATION_SERVICE : "is ordered in"
    STAY |o..o{ RESERVATION_SERVICE : "is charged to"
    RESERVATION ||--o{ RESERVATION_DISCOUNT : receives
    DISCOUNT ||--o{ RESERVATION_DISCOUNT : "is given in"
    RESERVATION ||..o{ ADDITIONAL_CHARGE : incurs
    STAY |o..o{ ADDITIONAL_CHARGE : "is raised in"
    STAY ||..o{ RESERVATION_CHANGE : "is changed by"
    ROOM_CATEGORY ||..o{ RESERVATION_CHANGE : "old category"
    ROOM_CATEGORY ||..o{ RESERVATION_CHANGE : "new category"
    RESERVATION ||--o| CANCELLATION : "is a"
    RESERVATION ||--o| NO_SHOW : "is a"
    RESERVATION ||..o| BILL : "is billed by"
    RESERVATION ||..o{ PAYMENT : "is paid by"
    ROOM ||..o{ MAINTENANCE : undergoes
```

**Normal form.** Every non-key attribute depends on the whole key and nothing else, so the tables are in 3NF, except where a value is deliberately stored twice:

- **`STAY.hotel_id`** (denormalisation, W10 "duplicating FK attributes in 1:\*", M1): a copy of `RESERVATION.hotel_id`, so queries that filter stays by hotel read STAY without joining RESERVATION; triggers keep it equal (`M1_objects.sql`). It is also the direct STAY-HOTEL relationship the lecturer recommends against a chasm trap (1 Oct). Its performance gain is simulated in the separate database `GSHG_OPT` (`M1_optimisation.sql`, D13).
- `BILL` totals: a snapshot taken at check-out, so the issued bill does not change if a detail row is edited later.
- `STAY_NIGHT.rate_charged`, `RESERVATION_SERVICE.charge_amount`, `RESERVATION_DISCOUNT.discount_amount`: prices at the time of sale, not copies, because they cannot be derived again once rates change.

Composite FKs: `RESERVATION_SERVICE (stay_id, reservation_id)` and `ADDITIONAL_CHARGE (stay_id, reservation_id)` reference `STAY (stay_id, reservation_id)`, so a charge can only be put on a room of its own reservation.

**Referential actions (ON DELETE / ON UPDATE).** Every FK in `sql/01_tables.sql` states its action (lecture 22 Oct 0:43, 29 Oct 0:02). ON UPDATE is NO ACTION everywhere because every key is an IDENTITY surrogate that never changes. ON DELETE:

| FK (child -> parent) | ON DELETE | Why |
|---|---|---|
| STAY -> RESERVATION | CASCADE | A stay is one room of the booking and means nothing without it. |
| STAY_NIGHT -> STAY | CASCADE | Nightly prices belong to the stay. |
| STAY_OCCUPANT -> STAY | CASCADE | Who sleeps in the room belongs to the stay. |
| STAY_EXTRA -> STAY | CASCADE | Beds and cots booked for the stay. |
| RESERVATION_SERVICE -> RESERVATION | CASCADE | Services ordered under the booking. |
| RESERVATION_DISCOUNT -> RESERVATION | CASCADE | Discounts given to the booking. |
| ROOM_RATE -> RATE_PLAN | CASCADE | A plan's prices are part of the plan (a plan already used by a reservation is still protected by RESERVATION -> RATE_PLAN). |
| BILL, PAYMENT, ADDITIONAL_CHARGE -> RESERVATION | NO ACTION | Money: a billed or paid booking must never disappear. |
| CANCELLATION, NO_SHOW -> RESERVATION | NO ACTION | The outcome is history; the composite FK on `status` also stops the status changing under the subtype row. |
| RESERVATION_CHANGE -> STAY | NO ACTION | Audit history of changes. |
| RESERVATION_SERVICE -> STAY, ADDITIONAL_CHARGE -> STAY (composite) | NO ACTION | SQL Server allows only one cascade path to a table; the RESERVATION path already cascades. |
| All lookups: ROOM, ROOM_RATE, RESERVATION, EXTRA_ITEM, SERVICE -> HOTEL; -> ROOM_CATEGORY, GUEST, SERVICE_TYPE, SERVICE, EXTRA_ITEM, DISCOUNT, ROOM; MAINTENANCE -> ROOM | NO ACTION | Reference data in use by bookings or history cannot be deleted; retire it instead. |

So a pending booking with no money and no outcome can be deleted with all its rooms, nights and services in one statement, while any booking with a bill, payment, cancellation or no-show is protected (base test B8). No FK uses SET NULL: the nullable FKs (`STAY.room_id`, `RESERVATION_SERVICE.stay_id`, `ADDITIONAL_CHARGE.stay_id`) are history, so a row must not silently lose its room. A CASCADE target table cannot also have an INSTEAD OF DELETE trigger (SQL Server rule), which members must keep in mind.

## 3a. Why each table exists (viva prep)

The lecturer asks "why a table, why a column, is it necessary?" (24 Nov 1:10; 9 Dec 0:05). One line each:

| Table | Why it is a table and not a column |
|---|---|
| HOTEL | Four hotels, each with its own rooms, rates, services, stock and check-in deadline. |
| ROOM_CATEGORY | Categories (Standard, Deluxe, Suite...) are shared by all hotels and requested before a room is known. |
| ROOM | Each physical room has its own number, capacity, accessibility and maintenance. |
| RATE_PLAN | Plans (flexible, non-refundable...) carry their own no-show charge % and apply across hotels. |
| ROOM_RATE | A rate depends on hotel x category x plan x date period, so it cannot be a column of any one of them. |
| GUEST | Bookers and occupants are the same people; age (from dob) drives child and adult rules. |
| RESERVATION | One booking with one or more rooms, one booker, one plan and one status. |
| STAY | One room within a reservation, with its own dates and assigned room ("one or more rooms under a single reservation"). |
| STAY_NIGHT | Bridge STAY-ROOM_RATE: keeps the price charged each night, so a later rate change does not alter old bills. |
| STAY_OCCUPANT | Bridge GUEST-STAY: who is in each room (occupancy limit, adult rule, child rate). |
| EXTRA_ITEM | Extra beds and cots have a stock per hotel ("subject to availability"). |
| STAY_EXTRA | Bridge STAY-EXTRA_ITEM: which stay uses how many, checked against stock. |
| SERVICE_TYPE | Groups services (airport transfer, breakfast, parking, spa) for reporting across hotels. |
| SERVICE | Each hotel's priced service with its charge basis (per person, room or reservation). |
| RESERVATION_SERVICE | Bridge RESERVATION-SERVICE: what was ordered, when, how many, at what charge. |
| DISCOUNT | Named promotions with a type and value, reused across bookings. |
| RESERVATION_DISCOUNT | Bridge RESERVATION-DISCOUNT: the RM amount given, fixed when applied. |
| ADDITIONAL_CHARGE | Ad-hoc charges (minibar, laundry) that are not catalogue services but must reach the bill. |
| RESERVATION_CHANGE | The brief requires changes to dates or category to be tracked with the price difference; a column would keep only the latest. |
| CANCELLATION | EER subtype: only cancelled bookings have a cancel time and charge (avoids NULL columns on RESERVATION). |
| NO_SHOW | EER subtype: only no-shows have a recorded time and rate-plan charge. |
| BILL | The final bill issued at check-out, a snapshot that does not change if detail rows are edited later. |
| PAYMENT | A booking can be paid in several parts and refunded, so payments are many per reservation. |
| MAINTENANCE | A room can be out of service many times; each period blocks assignment. |

## 4. Connection traps (W2 s6-15)

- **Chasm trap, RESERVATION to ROOM to HOTEL.** A stay is assigned to zero or one room (`STAY.room_id` is null until a room is given). Through ROOM alone, a pending stay leads to no hotel and no category. The design avoids this the same way as W2 s14: RESERVATION has its own FK to HOTEL, and STAY has its own FK to ROOM_CATEGORY (the category requested).
- **Chasm trap, RESERVATION_SERVICE to STAY.** A per-reservation service has no room, so the reservation cannot be reached through STAY. RESERVATION_SERVICE (and ADDITIONAL_CHARGE) therefore have a direct FK to RESERVATION. The composite FK makes sure that, when both paths exist, they lead to the same reservation.
- **Fan trap, HOTEL to ROOM and to RESERVATION.** Both hang off HOTEL as 1:\*, so "which room does reservation 1019 use?" cannot be answered through HOTEL. The answer runs through the chain RESERVATION to STAY to ROOM, never through HOTEL. Likewise the booker (RESERVATION.booker_id) is not assumed to be an occupant; occupants come only from STAY_OCCUPANT.

## 5. Business rules and where they are enforced

| Brief rule | Enforced by |
|---|---|
| A room cannot be assigned to overlapping active stays | `trg_Stay_NoOverlap`, `trg_Reservation_NoOverlapOnReactivate` (M1) |
| Rates vary by hotel, category and date (one rate per night) | `trg_RoomRate_NoOverlap` (base) |
| Services charged per person, per room or per reservation | `CK_SERVICE_charge_basis`, `trg_ReservationService_Charge` (base) |
| Extra beds and cots subject to availability | `trg_StayExtra_Stock` (base) |
| Child under 12 at a reduced rate; infant under 2 free without extra bed | `vw_StayNightCharge` (base) |
| Final bill: rooms, services, discounts, additional charges | `BILL`, `RESERVATION_DISCOUNT`, `ADDITIONAL_CHARGE` (base); billing procedure (M5) |
| Cancellation < 48 h charged the first night; no-show charged by rate plan | CANCELLATION / NO_SHOW subtypes (base); procedure and trigger (M4) |
| Max occupancy; at least one adult per occupied room | M2 trigger |
| No assignment during maintenance | M5 trigger |

## 6. Assumptions (for report section 1.3)

1. The reference date ("today") of the test data is 19 Oct 2026. Date-sensitive queries take it as a parameter (`@as_of`) instead of `GETDATE()`, so results can be reproduced.
2. All money is in Malaysian ringgit (RM), the group's reporting currency; `currency_code` keeps the ISO code `MYR`.
3. An active stay is one whose reservation is not `Cancelled` and not `NoShow`; only active stays hold a room.
4. A no-show is recorded with status `NoShow` and a NO_SHOW row; it is not a cancellation.
5. The nightly rate is per room and covers every occupant aged 12 or over. Each child aged 2 to 11 on the check-in date adds `child_rate_pct` of the night's rate; an infant under 2 adds nothing. An extra bed or cot is charged per night through STAY_EXTRA.
6. Guests aged 12 to 17 are neither adults (18+) nor children (under 12): they cannot be the required adult, and they pay no child supplement.
7. Ages are not stored; they are worked out from `GUEST.dob` on the date that matters.
8. Outstanding balance = bill total (room + services + extra items + additional charges - discounts; 0 before check-out) + cancellation charge + no-show charge - payments + refunds. A negative balance is a deposit held.
9. `noshow_charge_pct` is a percentage of the reservation's booked room charge.
10. Discounts are recorded per reservation in RM when given; the 10% Deluxe promotion in the M3 query list is a calculated column, not stored.
11. Overdue maintenance (expected end before the reference date, no actual end) keeps the room out of service until an actual end date is recorded.
