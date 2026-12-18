/* =====================================================================
   01_tables.sql  -  GSHG database: tables, keys, base rules and indexes
   Owner: Lim Qi Cai (shared base script, group work; only Lim edits it)
   Source: design/erd.md v2 (logical ERD). Run first; drops and rebuilds
   the whole GSHG database, so all data is lost.

   What is here (group-owned, not counted as any member's 1c work):
   - Tables, PK/FK, UNIQUE and DEFAULT constraints.
   - Base CHECK constraints: dates in order, money >= 0, % in 0..100,
     quantities > 0, fixed value lists (CK_*).
   - The EER outcome subtypes CANCELLATION and NO_SHOW (W2 s20-29):
     disjoint, partial; subtype PK = PK,FK to RESERVATION; the
     discriminator is RESERVATION.status (decision D6).
   - Composite FKs so a service or additional charge can only be put on
     a room (STAY) of its own reservation.
   - Rules the dropped M3 slot owned (decision D4) and the brief rules
     nobody owned: rate periods must not overlap, service charges are
     computed from the charge basis, extra beds/cots are limited by
     stock. These are triggers because they compare rows (W6).
   - vw_StayNightCharge: the child rate rule (child 2-11 pays
     child_rate_pct of the nightly rate; infant under 2 is free).
   - Supporting non-clustered indexes (SQL Server does not index FKs).
   - Every FK states its referential action (lecture 22 Oct, 29 Oct):
     ON DELETE CASCADE only where the child is owned by its parent and
     means nothing alone (a pending booking's stays, nights, occupants,
     extras, services and discounts; a rate plan's rates). ON DELETE NO
     ACTION everywhere history or money must be protected (bills,
     payments, cancellations, no-shows, changes, additional charges) and
     on every lookup (hotel, room, category, guest, service, discount):
     a reservation that has been billed, paid or given an outcome cannot
     be deleted. ON UPDATE NO ACTION throughout: every key is an IDENTITY
     surrogate and never changes. No SET NULL: the only nullable FKs
     (STAY.room_id, RESERVATION_SERVICE.stay_id, ADDITIONAL_CHARGE.stay_id)
     record history, so the row must not silently lose its room.
     FK_RESERVATION_SERVICE_STAY and FK_ADDITIONAL_CHARGE_STAY stay NO
     ACTION because SQL Server allows only one cascade path to a table.

   NOT here: each member's constraint, denormalisation, procedure,
   function and trigger (M1_.. to M5_.. folders). M1_objects.sql adds
   STAY.hotel_id (M1's W10 strategy). No volume data and no optimisation
   experiments here: those run in the separate database GSHG_OPT
   (sql/opt/, decision D13).
   ===================================================================== */

USE master;
GO

IF DB_ID(N'GSHG') IS NOT NULL
BEGIN
    ALTER DATABASE GSHG SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE GSHG;
END
GO

CREATE DATABASE GSHG;
GO

USE GSHG;
GO

/* ---------- Hotels, rooms, categories, rates ---------- */

CREATE TABLE HOTEL (
    hotel_id          INT IDENTITY(1,1) NOT NULL,
    name              NVARCHAR(100)     NOT NULL,
    country           NVARCHAR(60)      NOT NULL,
    city              NVARCHAR(60)      NOT NULL,
    currency_code     CHAR(3)           NOT NULL,
    checkin_deadline  TIME(0)           NOT NULL,   -- guest not arrived by this time = no-show
    CONSTRAINT PK_HOTEL PRIMARY KEY (hotel_id)
);

CREATE TABLE ROOM_CATEGORY (
    category_id    INT IDENTITY(1,1) NOT NULL,
    category_name  NVARCHAR(30)      NOT NULL,
    CONSTRAINT PK_ROOM_CATEGORY PRIMARY KEY (category_id),
    CONSTRAINT UQ_ROOM_CATEGORY_name UNIQUE (category_name)
);

CREATE TABLE ROOM (
    room_id        INT IDENTITY(1,1) NOT NULL,
    hotel_id       INT               NOT NULL,
    category_id    INT               NOT NULL,
    room_no        NVARCHAR(10)      NOT NULL,
    max_occupancy  TINYINT           NOT NULL,
    is_accessible  BIT               NOT NULL CONSTRAINT DF_ROOM_is_accessible DEFAULT 0,
    CONSTRAINT PK_ROOM PRIMARY KEY (room_id),
    CONSTRAINT UQ_ROOM_hotel_room_no UNIQUE (hotel_id, room_no),
    CONSTRAINT FK_ROOM_HOTEL FOREIGN KEY (hotel_id) REFERENCES HOTEL (hotel_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_ROOM_ROOM_CATEGORY FOREIGN KEY (category_id) REFERENCES ROOM_CATEGORY (category_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ROOM_max_occupancy CHECK (max_occupancy BETWEEN 1 AND 10)
);

CREATE TABLE RATE_PLAN (
    rate_plan_id       INT IDENTITY(1,1) NOT NULL,
    plan_name          NVARCHAR(50)      NOT NULL,
    noshow_charge_pct  DECIMAL(5,2)      NOT NULL,   -- % of the booked room charge
    CONSTRAINT PK_RATE_PLAN PRIMARY KEY (rate_plan_id),
    CONSTRAINT UQ_RATE_PLAN_name UNIQUE (plan_name),
    CONSTRAINT CK_RATE_PLAN_noshow_pct CHECK (noshow_charge_pct BETWEEN 0 AND 100)
);

CREATE TABLE ROOM_RATE (
    rate_id         INT IDENTITY(1,1) NOT NULL,
    hotel_id        INT               NOT NULL,
    category_id     INT               NOT NULL,
    rate_plan_id    INT               NOT NULL,
    start_date      DATE              NOT NULL,
    end_date        DATE              NOT NULL,   -- inclusive
    nightly_rate    DECIMAL(10,2)     NOT NULL,   -- per room per night; covers occupants aged 12+
    child_rate_pct  DECIMAL(5,2)      NOT NULL,   -- each child aged 2-11 adds this % of nightly_rate
    CONSTRAINT PK_ROOM_RATE PRIMARY KEY (rate_id),
    CONSTRAINT FK_ROOM_RATE_HOTEL FOREIGN KEY (hotel_id) REFERENCES HOTEL (hotel_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_ROOM_RATE_ROOM_CATEGORY FOREIGN KEY (category_id) REFERENCES ROOM_CATEGORY (category_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_ROOM_RATE_RATE_PLAN FOREIGN KEY (rate_plan_id) REFERENCES RATE_PLAN (rate_plan_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT CK_ROOM_RATE_dates CHECK (end_date >= start_date),
    CONSTRAINT CK_ROOM_RATE_amounts CHECK (nightly_rate >= 0 AND child_rate_pct BETWEEN 0 AND 100)
);

/* ---------- Guests, reservations, stays ---------- */

CREATE TABLE GUEST (
    guest_id   INT IDENTITY(1,1) NOT NULL,
    full_name  NVARCHAR(100)     NOT NULL,
    dob        DATE              NOT NULL,
    email      NVARCHAR(254)     NULL,      -- occupants may be children
    phone      NVARCHAR(20)      NULL,
    CONSTRAINT PK_GUEST PRIMARY KEY (guest_id)
);

-- status is also the subtype discriminator for CANCELLATION ('Cancelled')
-- and NO_SHOW ('NoShow'). Its list of values is M4's constraint.
CREATE TABLE RESERVATION (
    reservation_id  INT IDENTITY(1,1) NOT NULL,
    hotel_id        INT               NOT NULL,
    booker_id       INT               NOT NULL,
    rate_plan_id    INT               NOT NULL,
    status          NVARCHAR(20)      NOT NULL CONSTRAINT DF_RESERVATION_status DEFAULT N'Pending',
    created_at      DATETIME2(0)      NOT NULL CONSTRAINT DF_RESERVATION_created_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_RESERVATION PRIMARY KEY (reservation_id),
    -- target of the subtype FKs: a subtype row needs the matching status
    CONSTRAINT UQ_RESERVATION_id_status UNIQUE (reservation_id, status),
    CONSTRAINT FK_RESERVATION_HOTEL FOREIGN KEY (hotel_id) REFERENCES HOTEL (hotel_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_RESERVATION_GUEST FOREIGN KEY (booker_id) REFERENCES GUEST (guest_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_RESERVATION_RATE_PLAN FOREIGN KEY (rate_plan_id) REFERENCES RATE_PLAN (rate_plan_id) ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE STAY (
    stay_id               INT IDENTITY(1,1) NOT NULL,
    reservation_id        INT               NOT NULL,
    room_id               INT               NULL,       -- null until a room is assigned
    category_id           INT               NOT NULL,   -- requested category
    scheduled_checkin     DATETIME2(0)      NOT NULL,
    scheduled_checkout    DATETIME2(0)      NOT NULL,
    actual_checkin        DATETIME2(0)      NULL,
    actual_checkout       DATETIME2(0)      NULL,
    accessible_requested  BIT               NOT NULL CONSTRAINT DF_STAY_accessible_requested DEFAULT 0,
    CONSTRAINT PK_STAY PRIMARY KEY (stay_id),
    -- target of the composite FKs from RESERVATION_SERVICE and ADDITIONAL_CHARGE
    CONSTRAINT UQ_STAY_stay_reservation UNIQUE (stay_id, reservation_id),
    CONSTRAINT FK_STAY_RESERVATION FOREIGN KEY (reservation_id) REFERENCES RESERVATION (reservation_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_STAY_ROOM FOREIGN KEY (room_id) REFERENCES ROOM (room_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_STAY_ROOM_CATEGORY FOREIGN KEY (category_id) REFERENCES ROOM_CATEGORY (category_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    -- check-out needs a check-in, and comes after it (scheduled dates are M1's CK_STAY_dates)
    CONSTRAINT CK_STAY_actual_dates CHECK (actual_checkout IS NULL
                                           OR (actual_checkin IS NOT NULL AND actual_checkout > actual_checkin))
);

CREATE TABLE STAY_NIGHT (
    stay_id       INT            NOT NULL,
    night_date    DATE           NOT NULL,
    rate_charged  DECIMAL(10,2)  NOT NULL,   -- room rate at time of booking
    CONSTRAINT PK_STAY_NIGHT PRIMARY KEY (stay_id, night_date),
    CONSTRAINT FK_STAY_NIGHT_STAY FOREIGN KEY (stay_id) REFERENCES STAY (stay_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT CK_STAY_NIGHT_rate CHECK (rate_charged >= 0)
);

CREATE TABLE STAY_OCCUPANT (
    stay_id   INT NOT NULL,
    guest_id  INT NOT NULL,
    CONSTRAINT PK_STAY_OCCUPANT PRIMARY KEY (stay_id, guest_id),
    CONSTRAINT FK_STAY_OCCUPANT_STAY FOREIGN KEY (stay_id) REFERENCES STAY (stay_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_STAY_OCCUPANT_GUEST FOREIGN KEY (guest_id) REFERENCES GUEST (guest_id) ON DELETE NO ACTION ON UPDATE NO ACTION
);

/* ---------- Extra beds and baby cots ---------- */

CREATE TABLE EXTRA_ITEM (
    item_id       INT IDENTITY(1,1) NOT NULL,
    hotel_id      INT               NOT NULL,
    item_name     NVARCHAR(50)      NOT NULL,
    daily_charge  DECIMAL(10,2)     NOT NULL,
    total_stock   INT               NOT NULL,
    CONSTRAINT PK_EXTRA_ITEM PRIMARY KEY (item_id),
    CONSTRAINT FK_EXTRA_ITEM_HOTEL FOREIGN KEY (hotel_id) REFERENCES HOTEL (hotel_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_EXTRA_ITEM_amounts CHECK (daily_charge >= 0 AND total_stock >= 0)
);

CREATE TABLE STAY_EXTRA (
    stay_extra_id  INT IDENTITY(1,1) NOT NULL,
    stay_id        INT               NOT NULL,
    item_id        INT               NOT NULL,
    quantity       INT               NOT NULL,
    charge_amount  DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_STAY_EXTRA PRIMARY KEY (stay_extra_id),
    CONSTRAINT FK_STAY_EXTRA_STAY FOREIGN KEY (stay_id) REFERENCES STAY (stay_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_STAY_EXTRA_EXTRA_ITEM FOREIGN KEY (item_id) REFERENCES EXTRA_ITEM (item_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_STAY_EXTRA_amounts CHECK (quantity > 0 AND charge_amount >= 0)
);

/* ---------- Optional services ---------- */

CREATE TABLE SERVICE_TYPE (
    service_type_id  INT IDENTITY(1,1) NOT NULL,
    type_name        NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_SERVICE_TYPE PRIMARY KEY (service_type_id),
    CONSTRAINT UQ_SERVICE_TYPE_name UNIQUE (type_name)
);

CREATE TABLE SERVICE (
    service_id       INT IDENTITY(1,1) NOT NULL,
    hotel_id         INT               NOT NULL,
    service_type_id  INT               NOT NULL,
    service_name     NVARCHAR(100)     NOT NULL,
    charge_basis     NVARCHAR(20)      NOT NULL,
    unit_price       DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_SERVICE PRIMARY KEY (service_id),
    CONSTRAINT FK_SERVICE_HOTEL FOREIGN KEY (hotel_id) REFERENCES HOTEL (hotel_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_SERVICE_SERVICE_TYPE FOREIGN KEY (service_type_id) REFERENCES SERVICE_TYPE (service_type_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_SERVICE_charge_basis CHECK (charge_basis IN (N'Per person', N'Per room', N'Per reservation')),
    CONSTRAINT CK_SERVICE_unit_price CHECK (unit_price >= 0)
);

CREATE TABLE RESERVATION_SERVICE (
    res_service_id  INT IDENTITY(1,1) NOT NULL,
    reservation_id  INT               NOT NULL,
    service_id      INT               NOT NULL,
    stay_id         INT               NULL,       -- room the service is charged to (per person / per room)
    service_date    DATE              NOT NULL,
    quantity        INT               NOT NULL,
    charge_amount   DECIMAL(10,2)     NOT NULL CONSTRAINT DF_RESERVATION_SERVICE_charge DEFAULT 0,  -- set by trg_ReservationService_Charge
    CONSTRAINT PK_RESERVATION_SERVICE PRIMARY KEY (res_service_id),
    CONSTRAINT FK_RESERVATION_SERVICE_RESERVATION FOREIGN KEY (reservation_id) REFERENCES RESERVATION (reservation_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_RESERVATION_SERVICE_SERVICE FOREIGN KEY (service_id) REFERENCES SERVICE (service_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    -- composite FK: the room charged must be a room of the same reservation
    CONSTRAINT FK_RESERVATION_SERVICE_STAY FOREIGN KEY (stay_id, reservation_id) REFERENCES STAY (stay_id, reservation_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_RESERVATION_SERVICE_amounts CHECK (quantity > 0 AND charge_amount >= 0)
);

/* ---------- Changes ---------- */

CREATE TABLE RESERVATION_CHANGE (
    change_id         INT IDENTITY(1,1) NOT NULL,
    stay_id           INT               NOT NULL,
    old_category_id   INT               NOT NULL,
    new_category_id   INT               NOT NULL,
    old_checkin       DATETIME2(0)      NOT NULL,
    old_checkout      DATETIME2(0)      NOT NULL,
    new_checkin       DATETIME2(0)      NOT NULL,
    new_checkout      DATETIME2(0)      NOT NULL,
    price_difference  DECIMAL(10,2)     NOT NULL,   -- new price - old price (negative = cheaper)
    changed_at        DATETIME2(0)      NOT NULL CONSTRAINT DF_RESERVATION_CHANGE_changed_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_RESERVATION_CHANGE PRIMARY KEY (change_id),
    CONSTRAINT FK_RESERVATION_CHANGE_STAY FOREIGN KEY (stay_id) REFERENCES STAY (stay_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_RESERVATION_CHANGE_ROOM_CATEGORY_old FOREIGN KEY (old_category_id) REFERENCES ROOM_CATEGORY (category_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_RESERVATION_CHANGE_ROOM_CATEGORY_new FOREIGN KEY (new_category_id) REFERENCES ROOM_CATEGORY (category_id) ON DELETE NO ACTION ON UPDATE NO ACTION
);

/* ---------- Reservation outcome: EER subtypes (disjoint, partial) ----------
   CANCELLATION and NO_SHOW are subtypes of RESERVATION (W2 s20-29).
   - PK = PK,FK: the subtype shares the reservation's key (1:1).
   - Disjoint: each subtype row carries a fixed status (persisted computed
     column) and its FK points at RESERVATION (reservation_id, status).
     A reservation has one status, so it can be in at most one subtype,
     and its status cannot leave 'Cancelled'/'NoShow' while the subtype
     row exists (the FK blocks the update).
   - Partial: Pending, Confirmed, Checked In and Checked Out reservations
     have no subtype row.
   Order of writes: set RESERVATION.status first, then insert the subtype. */

CREATE TABLE CANCELLATION (
    reservation_id   INT           NOT NULL,
    status           AS CAST(N'Cancelled' AS NVARCHAR(20)) PERSISTED,   -- discriminator value
    cancelled_at     DATETIME2(0)  NOT NULL CONSTRAINT DF_CANCELLATION_cancelled_at DEFAULT SYSDATETIME(),
    charge_amount    DECIMAL(10,2) NOT NULL CONSTRAINT DF_CANCELLATION_charge_amount DEFAULT 0,
    CONSTRAINT PK_CANCELLATION PRIMARY KEY (reservation_id),
    CONSTRAINT FK_CANCELLATION_RESERVATION FOREIGN KEY (reservation_id, status)
        REFERENCES RESERVATION (reservation_id, status) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_CANCELLATION_charge CHECK (charge_amount >= 0)
);

CREATE TABLE NO_SHOW (
    reservation_id  INT           NOT NULL,
    status          AS CAST(N'NoShow' AS NVARCHAR(20)) PERSISTED,      -- discriminator value
    recorded_at     DATETIME2(0)  NOT NULL CONSTRAINT DF_NO_SHOW_recorded_at DEFAULT SYSDATETIME(),
    charge_amount   DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_NO_SHOW PRIMARY KEY (reservation_id),
    CONSTRAINT FK_NO_SHOW_RESERVATION FOREIGN KEY (reservation_id, status)
        REFERENCES RESERVATION (reservation_id, status) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_NO_SHOW_charge CHECK (charge_amount >= 0)
);

/* ---------- Discounts and additional charges ---------- */

CREATE TABLE DISCOUNT (
    discount_id     INT IDENTITY(1,1) NOT NULL,
    discount_name   NVARCHAR(50)      NOT NULL,
    discount_type   NVARCHAR(10)      NOT NULL,   -- Percent (of the room charge) or Amount (RM)
    discount_value  DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_DISCOUNT PRIMARY KEY (discount_id),
    CONSTRAINT UQ_DISCOUNT_name UNIQUE (discount_name),
    CONSTRAINT CK_DISCOUNT_value CHECK (discount_type IN (N'Percent', N'Amount')
                                        AND discount_value >= 0
                                        AND (discount_type = N'Amount' OR discount_value <= 100))
);

-- M:N RESERVATION x DISCOUNT: a reservation may get several discounts.
CREATE TABLE RESERVATION_DISCOUNT (
    reservation_id   INT           NOT NULL,
    discount_id      INT           NOT NULL,
    discount_amount  DECIMAL(10,2) NOT NULL,   -- RM taken off, fixed when applied
    applied_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_RESERVATION_DISCOUNT_applied_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_RESERVATION_DISCOUNT PRIMARY KEY (reservation_id, discount_id),
    CONSTRAINT FK_RESERVATION_DISCOUNT_RESERVATION FOREIGN KEY (reservation_id) REFERENCES RESERVATION (reservation_id) ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_RESERVATION_DISCOUNT_DISCOUNT FOREIGN KEY (discount_id) REFERENCES DISCOUNT (discount_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_RESERVATION_DISCOUNT_amount CHECK (discount_amount >= 0)
);

-- Charges raised during the stay that are not services or extra items
-- (minibar, laundry, damage, late check-out).
CREATE TABLE ADDITIONAL_CHARGE (
    additional_charge_id  INT IDENTITY(1,1) NOT NULL,
    reservation_id        INT               NOT NULL,
    stay_id               INT               NULL,      -- room it was raised in, if any
    description           NVARCHAR(100)     NOT NULL,
    amount                DECIMAL(10,2)     NOT NULL,
    charged_at            DATETIME2(0)      NOT NULL CONSTRAINT DF_ADDITIONAL_CHARGE_charged_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_ADDITIONAL_CHARGE PRIMARY KEY (additional_charge_id),
    CONSTRAINT FK_ADDITIONAL_CHARGE_RESERVATION FOREIGN KEY (reservation_id) REFERENCES RESERVATION (reservation_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_ADDITIONAL_CHARGE_STAY FOREIGN KEY (stay_id, reservation_id) REFERENCES STAY (stay_id, reservation_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ADDITIONAL_CHARGE_amount CHECK (amount >= 0)
);

/* ---------- Billing and payments ---------- */

-- Snapshot taken at check-out (W10: stored derived totals).
CREATE TABLE BILL (
    bill_id            INT IDENTITY(1,1) NOT NULL,
    reservation_id     INT               NOT NULL,
    room_charge        DECIMAL(10,2)     NOT NULL,   -- nights + child supplements (vw_StayNightCharge)
    service_charge     DECIMAL(10,2)     NOT NULL,   -- RESERVATION_SERVICE
    extra_charge       DECIMAL(10,2)     NOT NULL,   -- STAY_EXTRA (beds, cots)
    additional_charge  DECIMAL(10,2)     NOT NULL CONSTRAINT DF_BILL_additional_charge DEFAULT 0,  -- ADDITIONAL_CHARGE
    discount           DECIMAL(10,2)     NOT NULL CONSTRAINT DF_BILL_discount DEFAULT 0,           -- RESERVATION_DISCOUNT
    issued_at          DATETIME2(0)      NOT NULL CONSTRAINT DF_BILL_issued_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_BILL PRIMARY KEY (bill_id),
    CONSTRAINT UQ_BILL_reservation UNIQUE (reservation_id),
    CONSTRAINT FK_BILL_RESERVATION FOREIGN KEY (reservation_id) REFERENCES RESERVATION (reservation_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_BILL_amounts CHECK (room_charge >= 0 AND service_charge >= 0 AND extra_charge >= 0
                                      AND additional_charge >= 0 AND discount >= 0)
);

CREATE TABLE PAYMENT (
    payment_id      INT IDENTITY(1,1) NOT NULL,
    reservation_id  INT               NOT NULL,
    amount          DECIMAL(10,2)     NOT NULL,   -- always positive; pay_type gives the direction (M5's CHECK)
    method          NVARCHAR(30)      NOT NULL,
    pay_type        NVARCHAR(10)      NOT NULL,   -- Payment or Refund
    paid_at         DATETIME2(0)      NOT NULL CONSTRAINT DF_PAYMENT_paid_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_PAYMENT PRIMARY KEY (payment_id),
    CONSTRAINT FK_PAYMENT_RESERVATION FOREIGN KEY (reservation_id) REFERENCES RESERVATION (reservation_id) ON DELETE NO ACTION ON UPDATE NO ACTION
);

/* ---------- Maintenance ---------- */

CREATE TABLE MAINTENANCE (
    maintenance_id     INT IDENTITY(1,1) NOT NULL,
    room_id            INT               NOT NULL,
    start_date         DATE              NOT NULL,
    expected_end_date  DATE              NOT NULL,   -- (expected >= start is M5's CHECK)
    actual_end_date    DATE              NULL,       -- null = still under maintenance
    reason             NVARCHAR(200)     NOT NULL,
    CONSTRAINT PK_MAINTENANCE PRIMARY KEY (maintenance_id),
    CONSTRAINT FK_MAINTENANCE_ROOM FOREIGN KEY (room_id) REFERENCES ROOM (room_id) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_MAINTENANCE_actual_end CHECK (actual_end_date IS NULL OR actual_end_date >= start_date)
);
GO

/* =====================================================================
   Supporting indexes. SQL Server indexes PK and UNIQUE columns only;
   these cover the FK lookups and date-range searches the triggers and
   queries make. RESERVATION(hotel_id) and STAY(hotel_id) are left
   unindexed on purpose: M1's W10 comparison (in GSHG_OPT) measures that
   path.
   ===================================================================== */

CREATE INDEX IX_STAY_room_dates         ON STAY (room_id, scheduled_checkin) INCLUDE (scheduled_checkout, reservation_id);
CREATE INDEX IX_STAY_reservation        ON STAY (reservation_id);
CREATE INDEX IX_STAY_NIGHT_night_date   ON STAY_NIGHT (night_date) INCLUDE (rate_charged);
CREATE INDEX IX_STAY_OCCUPANT_guest     ON STAY_OCCUPANT (guest_id);
CREATE INDEX IX_RESERVATION_SERVICE_res ON RESERVATION_SERVICE (reservation_id);
CREATE INDEX IX_PAYMENT_reservation     ON PAYMENT (reservation_id) INCLUDE (amount, pay_type);
CREATE INDEX IX_MAINTENANCE_room        ON MAINTENANCE (room_id, start_date);
CREATE INDEX IX_ROOM_RATE_lookup        ON ROOM_RATE (hotel_id, category_id, rate_plan_id, start_date) INCLUDE (end_date, nightly_rate, child_rate_pct);
GO

/* =====================================================================
   View: vw_StayNightCharge (child and infant rate rule)
   Brief: "A child under 12 may stay at a reduced rate, while an infant
   under 2 may stay without an additional room charge if no extra bed is
   required."
   Rule used: the nightly rate is per room and covers every occupant aged
   12 or over. Each child aged 2-11 on the check-in date adds
   child_rate_pct % of that night's rate. An infant (under 2) adds
   nothing; an extra bed or cot is charged through STAY_EXTRA.
   Kept as a view, not a stored column, so it always follows the current
   occupants and the design stays in 3NF.
   Age = whole years on the check-in date (birthday counted correctly,
   unlike DATEDIFF(YEAR, ...)).
   ===================================================================== */

CREATE OR ALTER VIEW vw_StayNightCharge
AS
SELECT sn.stay_id,
       sn.night_date,
       sn.rate_charged,
       ISNULL(pct.child_rate_pct, 0)                        AS child_rate_pct,
       kids.children,
       CAST(ROUND(sn.rate_charged * ISNULL(pct.child_rate_pct, 0) / 100 * kids.children, 2)
            AS DECIMAL(10,2))                               AS child_charge,
       CAST(sn.rate_charged
            + ROUND(sn.rate_charged * ISNULL(pct.child_rate_pct, 0) / 100 * kids.children, 2)
            AS DECIMAL(10,2))                               AS night_total
FROM   STAY_NIGHT sn
JOIN   STAY s        ON s.stay_id = sn.stay_id
JOIN   RESERVATION r ON r.reservation_id = s.reservation_id
OUTER APPLY (SELECT TOP (1) rr.child_rate_pct
             FROM   ROOM_RATE rr
             WHERE  rr.hotel_id = r.hotel_id
               AND  rr.category_id = s.category_id
               AND  rr.rate_plan_id = r.rate_plan_id
               AND  sn.night_date BETWEEN rr.start_date AND rr.end_date) AS pct
CROSS APPLY (SELECT COUNT(*) AS children
             FROM   STAY_OCCUPANT o
             JOIN   GUEST g ON g.guest_id = o.guest_id
             WHERE  o.stay_id = s.stay_id
               AND  (CONVERT(INT, CONVERT(CHAR(8), CAST(s.scheduled_checkin AS DATE), 112))
                     - CONVERT(INT, CONVERT(CHAR(8), g.dob, 112))) / 10000 BETWEEN 2 AND 11) AS kids;
GO

/* =====================================================================
   Trigger (base, D4): trg_RoomRate_NoOverlap
   Business rule: "Room rates vary by hotel, room category, and stay
   date." Each night must have exactly one rate per hotel, category and
   rate plan, so two rate periods for the same combination must not
   overlap. Without this rule, pricing a night would find two rates
   (STAY_NIGHT primary key error) or the wrong one.
   Why a trigger: compares a row with other rows of ROOM_RATE (W6).
   ===================================================================== */

CREATE OR ALTER TRIGGER trg_RoomRate_NoOverlap
ON ROOM_RATE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    DECLARE @rate INT, @other INT;

    SELECT TOP (1) @rate = i.rate_id, @other = rr.rate_id
    FROM   inserted i
    JOIN   ROOM_RATE rr ON rr.hotel_id     = i.hotel_id
                       AND rr.category_id  = i.category_id
                       AND rr.rate_plan_id = i.rate_plan_id
                       AND rr.rate_id     <> i.rate_id
    WHERE  i.start_date <= rr.end_date
      AND  rr.start_date <= i.end_date;

    IF @other IS NOT NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Rate %d overlaps rate %d for the same hotel, room category and rate plan.', 16, 1, @rate, @other);
        RETURN;
    END;
END;
GO

/* =====================================================================
   Trigger (base, D4): trg_ReservationService_Charge
   Business rule: "Some services are charged per person, some per room,
   and others per reservation."
   - The service must be offered by the reservation's hotel.
   - Per person and per room services must name the room (stay) they
     are charged to (the composite FK already keeps it on the same
     reservation).
   - charge_amount is computed here, from the service price at the time
     of ordering:
        Per person      = unit_price x quantity x occupants of the room
        Per room        = unit_price x quantity
        Per reservation = unit_price x quantity
   Why a trigger: needs SERVICE, RESERVATION and STAY_OCCUPANT rows.
   The UPDATE below does not fire this trigger again (RECURSIVE_TRIGGERS
   is OFF by default).
   ===================================================================== */

CREATE OR ALTER TRIGGER trg_ReservationService_Charge
ON RESERVATION_SERVICE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    DECLARE @res INT, @svc NVARCHAR(100);

    SELECT TOP (1) @res = i.reservation_id, @svc = sv.service_name
    FROM   inserted i
    JOIN   SERVICE sv    ON sv.service_id = i.service_id
    JOIN   RESERVATION r ON r.reservation_id = i.reservation_id
    WHERE  sv.hotel_id <> r.hotel_id;
    IF @res IS NOT NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Service "%s" is not offered by the hotel of reservation %d.', 16, 1, @svc, @res);
        RETURN;
    END;

    SELECT TOP (1) @res = i.reservation_id, @svc = sv.service_name
    FROM   inserted i
    JOIN   SERVICE sv ON sv.service_id = i.service_id
    WHERE  sv.charge_basis IN (N'Per person', N'Per room') AND i.stay_id IS NULL;
    IF @res IS NOT NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Service "%s" is charged per person or per room, so reservation %d must name the room (stay_id).', 16, 1, @svc, @res);
        RETURN;
    END;

    SELECT TOP (1) @res = i.reservation_id, @svc = sv.service_name
    FROM   inserted i
    JOIN   SERVICE sv ON sv.service_id = i.service_id
    WHERE  sv.charge_basis = N'Per person'
      AND  NOT EXISTS (SELECT 1 FROM STAY_OCCUPANT o WHERE o.stay_id = i.stay_id);
    IF @res IS NOT NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Service "%s" is charged per person, but the room on reservation %d has no occupants recorded yet.', 16, 1, @svc, @res);
        RETURN;
    END;

    UPDATE rs
    SET    rs.charge_amount = sv.unit_price * i.quantity
                              * CASE sv.charge_basis
                                    WHEN N'Per person' THEN (SELECT COUNT(*) FROM STAY_OCCUPANT o WHERE o.stay_id = i.stay_id)
                                    ELSE 1
                                END
    FROM   RESERVATION_SERVICE rs
    JOIN   inserted i ON i.res_service_id = rs.res_service_id
    JOIN   SERVICE sv ON sv.service_id = i.service_id;
END;
GO

/* =====================================================================
   Trigger (base): trg_StayExtra_Stock
   Business rule: "Extra beds and baby cots are subject to availability."
   On any night, the items of one kind given to active stays must not
   exceed EXTRA_ITEM.total_stock, and the item must belong to the
   stay's hotel. Nights come from STAY_NIGHT. Active = reservation not
   Cancelled and not NoShow (same rule as M1).
   ===================================================================== */

CREATE OR ALTER TRIGGER trg_StayExtra_Stock
ON STAY_EXTRA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    DECLARE @item NVARCHAR(50), @night VARCHAR(10), @used INT, @stock INT, @stay INT;

    SELECT TOP (1) @item = e.item_name, @stay = i.stay_id
    FROM   inserted i
    JOIN   EXTRA_ITEM e  ON e.item_id = i.item_id
    JOIN   STAY s        ON s.stay_id = i.stay_id
    JOIN   RESERVATION r ON r.reservation_id = s.reservation_id
    WHERE  e.hotel_id <> r.hotel_id;
    IF @item IS NOT NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Item "%s" belongs to another hotel than stay %d.', 16, 1, @item, @stay);
        RETURN;
    END;

    SELECT TOP (1) @item = e.item_name, @night = CONVERT(VARCHAR(10), n.night_date, 120),
                   @used = u.used, @stock = e.total_stock
    FROM   (SELECT DISTINCT i.item_id, sn.night_date
            FROM   inserted i
            JOIN   STAY_NIGHT sn ON sn.stay_id = i.stay_id) n
    JOIN   EXTRA_ITEM e ON e.item_id = n.item_id
    CROSS APPLY (SELECT SUM(se.quantity) AS used
                 FROM   STAY_EXTRA se
                 JOIN   STAY_NIGHT sn2 ON sn2.stay_id = se.stay_id AND sn2.night_date = n.night_date
                 JOIN   STAY s         ON s.stay_id = se.stay_id
                 JOIN   RESERVATION r  ON r.reservation_id = s.reservation_id
                 WHERE  se.item_id = n.item_id
                   AND  r.status NOT IN (N'Cancelled', N'NoShow')) u
    WHERE  u.used > e.total_stock;
    IF @item IS NOT NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Not enough "%s" on %s: %d needed, %d in stock.', 16, 1, @item, @night, @used, @stock);
        RETURN;
    END;
END;
GO

-- Quick check: expect 24 tables.
SELECT COUNT(*) AS table_count FROM sys.tables;
GO
