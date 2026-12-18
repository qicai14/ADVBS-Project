/* =====================================================================
   04_base_tests.sql  -  tests of the base (group) rules in 01_tables.sql
   Owner: Lim Qi Cai (shared base script, group work)
   Run after 01 and 02 (and after any member objects; the results do
   not depend on them). Each test runs in its own transaction and is
   rolled back, so the data never changes. Every test prints PASS or FAIL.
   ===================================================================== */

USE GSHG;
GO
SET NOCOUNT ON;
GO

/* ---------- B1: rate periods must not overlap (trg_RoomRate_NoOverlap, D4) ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO ROOM_RATE (hotel_id, category_id, rate_plan_id, start_date, end_date, nightly_rate, child_rate_pct)
    VALUES (1, 2, 1, '2027-12-01', '2028-01-31', 500.00, 50.00);   -- overlaps 2026-07-01..2027-12-31
    PRINT 'FAIL B1a overlapping rate period accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%overlaps rate%' PRINT 'PASS B1a overlapping rate period rejected: ' + ERROR_MESSAGE();
    ELSE PRINT 'FAIL B1a unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO ROOM_RATE (hotel_id, category_id, rate_plan_id, start_date, end_date, nightly_rate, child_rate_pct)
    VALUES (1, 2, 1, '2028-01-01', '2028-12-31', 460.00, 50.00);   -- starts the day after the last period
    PRINT 'PASS B1b next rate period accepted';
END TRY
BEGIN CATCH
    PRINT 'FAIL B1b rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- B2: service charging (trg_ReservationService_Charge, D4) ---------- */
-- a) Per person: KL breakfast RM 45 x 2 days x 2 occupants of stay 5020 = 180.00
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO RESERVATION_SERVICE (reservation_id, service_id, stay_id, service_date, quantity)
    VALUES (1019, 2, 5020, '2027-02-11', 2);
    IF (SELECT charge_amount FROM RESERVATION_SERVICE WHERE res_service_id = SCOPE_IDENTITY()) = 180.00
        PRINT 'PASS B2a per-person charge computed: 45 x 2 x 2 occupants = 180.00';
    ELSE PRINT 'FAIL B2a wrong charge';
END TRY
BEGIN CATCH
    PRINT 'FAIL B2a raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- b) Per room service with no room named: rejected.
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO RESERVATION_SERVICE (reservation_id, service_id, stay_id, service_date, quantity)
    VALUES (1019, 3, NULL, '2027-02-11', 1);
    PRINT 'FAIL B2b per-room service without a room accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%must name the room%' PRINT 'PASS B2b per-room service without a room rejected';
    ELSE PRINT 'FAIL B2b unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- c) Service of another hotel: Singapore parking on a KL reservation.
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO RESERVATION_SERVICE (reservation_id, service_id, stay_id, service_date, quantity)
    VALUES (1019, 9, 5020, '2027-02-11', 1);
    PRINT 'FAIL B2c service of another hotel accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%not offered by the hotel%' PRINT 'PASS B2c service of another hotel rejected';
    ELSE PRINT 'FAIL B2c unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- d) Composite FK: a service charged to a room of ANOTHER reservation (stay 5021 is 1020's).
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO RESERVATION_SERVICE (reservation_id, service_id, stay_id, service_date, quantity)
    VALUES (1019, 3, 5021, '2027-02-14', 1);
    PRINT 'FAIL B2d service on another reservation''s room accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%FK_RESERVATION_SERVICE_STAY%' PRINT 'PASS B2d composite FK: room must belong to the same reservation';
    ELSE PRINT 'FAIL B2d unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- e) Composite FK on additional charges too.
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO ADDITIONAL_CHARGE (reservation_id, stay_id, description, amount) VALUES (1019, 5021, N'Minibar', 20.00);
    PRINT 'FAIL B2e additional charge on another reservation''s room accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%FK_ADDITIONAL_CHARGE_STAY%' PRINT 'PASS B2e additional charge must use a room of its reservation';
    ELSE PRINT 'FAIL B2e unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- B3: outcome subtypes are disjoint (EER, D6) ---------- */
-- a) A cancelled reservation cannot also be a no-show.
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO NO_SHOW (reservation_id, recorded_at, charge_amount) VALUES (1011, '2026-02-14 23:00', 0);
    PRINT 'FAIL B3a no-show row for a cancelled reservation accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%FK_NO_SHOW_RESERVATION%' PRINT 'PASS B3a cancelled reservation cannot also be a no-show';
    ELSE PRINT 'FAIL B3a unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- b) The discriminator cannot change while the subtype row exists.
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE RESERVATION SET status = N'NoShow' WHERE reservation_id = 1011;
    PRINT 'FAIL B3b status changed under an existing CANCELLATION row';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%FK_CANCELLATION_RESERVATION%' PRINT 'PASS B3b status locked while the CANCELLATION row exists';
    ELSE PRINT 'FAIL B3b unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- c) Cancelling: status first, then the subtype row -> accepted; subtype row first -> rejected.
BEGIN TRANSACTION;
DECLARE @first_fails BIT = 0;
BEGIN TRY
    INSERT INTO CANCELLATION (reservation_id, cancelled_at, charge_amount) VALUES (1022, '2027-01-10 10:00', 0);
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%FK_CANCELLATION_RESERVATION%' SET @first_fails = 1;
END CATCH;
BEGIN TRY
    UPDATE RESERVATION SET status = N'Cancelled' WHERE reservation_id = 1022;
    INSERT INTO CANCELLATION (reservation_id, cancelled_at, charge_amount) VALUES (1022, '2027-01-10 10:00', 0);
    IF @first_fails = 1 PRINT 'PASS B3c CANCELLATION needs status Cancelled first; then accepted';
    ELSE PRINT 'FAIL B3c CANCELLATION accepted for a Confirmed reservation';
END TRY
BEGIN CATCH
    PRINT 'FAIL B3c raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- B4: extra beds and cots limited by stock (trg_StayExtra_Stock) ---------- */
-- KL has 2 extra beds; stay 5004 (5-8 Mar 2026) uses 1. Two more on stay 5003, same nights: 3 > 2.
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY_EXTRA (stay_id, item_id, quantity, charge_amount) VALUES (5003, 1, 2, 480.00);
    PRINT 'FAIL B4a over-stock extra beds accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%Not enough%' PRINT 'PASS B4a over-stock rejected: ' + ERROR_MESSAGE();
    ELSE PRINT 'FAIL B4a unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY_EXTRA (stay_id, item_id, quantity, charge_amount) VALUES (5003, 1, 1, 240.00);
    PRINT 'PASS B4b last extra bed in stock accepted';
END TRY
BEGIN CATCH
    PRINT 'FAIL B4b rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY_EXTRA (stay_id, item_id, quantity, charge_amount) VALUES (5003, 6, 1, 90.00);  -- Singapore cot
    PRINT 'FAIL B4c item of another hotel accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%belongs to another hotel%' PRINT 'PASS B4c item of another hotel rejected';
    ELSE PRINT 'FAIL B4c unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- B5: child and infant rate (vw_StayNightCharge) ---------- */
-- 5002: KL Family 520.00/night, guest 4 (11) is a child -> +260.00; guest 5 (1) is an infant -> free.
-- 5004: KL Suite 900.00, guest 10 (10) child -> +450.00; guest 9 (15) pays no supplement.
-- 5025: Singapore Suite, guest 34 (1) infant -> no supplement.
DECLARE @c5002 DECIMAL(10,2), @k5002 INT, @c5004 DECIMAL(10,2), @c5025 DECIMAL(10,2);
SELECT @c5002 = MAX(child_charge), @k5002 = MAX(children) FROM vw_StayNightCharge WHERE stay_id = 5002;
SELECT @c5004 = MAX(child_charge) FROM vw_StayNightCharge WHERE stay_id = 5004;
SELECT @c5025 = MAX(child_charge) FROM vw_StayNightCharge WHERE stay_id = 5025;
IF @c5002 = 260.00 AND @k5002 = 1 AND @c5004 = 450.00 AND @c5025 = 0
    PRINT 'PASS B5 child pays 50% of the night (5002 +260, 5004 +450); infant free (5025)';
ELSE PRINT 'FAIL B5 got ' + ISNULL(CAST(@c5002 AS VARCHAR(12)), 'NULL') + ' / ' + ISNULL(CAST(@c5004 AS VARCHAR(12)), 'NULL')
         + ' / ' + ISNULL(CAST(@c5025 AS VARCHAR(12)), 'NULL');
GO

/* ---------- B6: outstanding balance formula (design/erd.md section 6) ----------
   balance = bill total (room + service + extra + additional - discount, 0 if no bill)
           + cancellation charge + no-show charge - payments + refunds.
   Expect exactly two finished reservations owing money: 1002 (200.00) and 1017 (146.00). */
DECLARE @owing NVARCHAR(200);
WITH bal AS (
    SELECT r.reservation_id,
           ISNULL(b.room_charge + b.service_charge + b.extra_charge + b.additional_charge - b.discount, 0)
         + ISNULL(c.charge_amount, 0) + ISNULL(n.charge_amount, 0)
         - ISNULL((SELECT SUM(CASE p.pay_type WHEN N'Refund' THEN -p.amount ELSE p.amount END)
                   FROM PAYMENT p WHERE p.reservation_id = r.reservation_id), 0) AS balance
    FROM RESERVATION r
    LEFT JOIN BILL b         ON b.reservation_id = r.reservation_id
    LEFT JOIN CANCELLATION c ON c.reservation_id = r.reservation_id
    LEFT JOIN NO_SHOW n      ON n.reservation_id = r.reservation_id
    WHERE r.status IN (N'Checked Out', N'Cancelled', N'NoShow')
)
SELECT @owing = STRING_AGG(CAST(reservation_id AS VARCHAR(10)) + '=' + CAST(balance AS VARCHAR(12)), ',')
                WITHIN GROUP (ORDER BY reservation_id)
FROM bal WHERE balance <> 0;
IF @owing = '1002=200.00,1017=146.00'
    PRINT 'PASS B6 only 1002 (200.00) and 1017 (146.00) owe money; cancellations and no-shows settled';
ELSE PRINT 'FAIL B6 got ' + ISNULL(@owing, 'none');
GO

/* ---------- B7: base CHECK constraints ---------- */
BEGIN TRANSACTION;
DECLARE @passes INT = 0;
BEGIN TRY INSERT INTO ROOM_RATE (hotel_id, category_id, rate_plan_id, start_date, end_date, nightly_rate, child_rate_pct)
          VALUES (4, 3, 1, '2026-01-01', '2026-12-31', -1, 50); END TRY
BEGIN CATCH IF ERROR_MESSAGE() LIKE '%CK_ROOM_RATE_amounts%' SET @passes += 1; END CATCH;
BEGIN TRY UPDATE STAY SET actual_checkout = '2027-02-12 12:00' WHERE stay_id = 5020; END TRY      -- no check-in yet
BEGIN CATCH IF ERROR_MESSAGE() LIKE '%CK_STAY_actual_dates%' SET @passes += 1; END CATCH;
BEGIN TRY UPDATE SERVICE SET charge_basis = N'Per night' WHERE service_id = 1; END TRY
BEGIN CATCH IF ERROR_MESSAGE() LIKE '%CK_SERVICE_charge_basis%' SET @passes += 1; END CATCH;
BEGIN TRY INSERT INTO DISCOUNT (discount_name, discount_type, discount_value) VALUES (N'Bad', N'Percent', 120); END TRY
BEGIN CATCH IF ERROR_MESSAGE() LIKE '%CK_DISCOUNT_value%' SET @passes += 1; END CATCH;
BEGIN TRY UPDATE MAINTENANCE SET actual_end_date = '2026-01-01' WHERE maintenance_id = 2; END TRY
BEGIN CATCH IF ERROR_MESSAGE() LIKE '%CK_MAINTENANCE_actual_end%' SET @passes += 1; END CATCH;
IF @passes = 5 PRINT 'PASS B7 base CHECKs (negative rate, check-out without check-in, charge basis, discount > 100%, maintenance end)';
ELSE PRINT 'FAIL B7 only ' + CAST(@passes AS VARCHAR(2)) + ' of 5 CHECKs fired';
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- B8: FK referential actions (01_tables.sql header) ----------
   a) Deleting a pending reservation with no money attached cascades to
      its owned rows (stays, nights, services).
   b) Deleting a billed reservation is blocked by FK_BILL_RESERVATION
      (NO ACTION protects history). */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO RESERVATION_SERVICE (reservation_id, service_id, stay_id, service_date, quantity)
    SELECT TOP (1) 1021, sv.service_id, s.stay_id, CAST(s.scheduled_checkin AS DATE), 1
    FROM   STAY s
    JOIN   RESERVATION r ON r.reservation_id = s.reservation_id
    JOIN   SERVICE sv    ON sv.hotel_id = r.hotel_id
    WHERE  s.reservation_id = 1021
    ORDER BY s.stay_id, sv.service_id;
    DELETE FROM RESERVATION WHERE reservation_id = 1021;
    IF NOT EXISTS (SELECT 1 FROM STAY WHERE reservation_id = 1021)
       AND NOT EXISTS (SELECT 1 FROM RESERVATION_SERVICE WHERE reservation_id = 1021)
       AND NOT EXISTS (SELECT 1 FROM STAY_NIGHT sn WHERE sn.stay_id NOT IN (SELECT stay_id FROM STAY))
        PRINT 'PASS B8a pending reservation 1021 deleted; stays, nights and services cascaded';
    ELSE PRINT 'FAIL B8a child rows left behind';
END TRY
BEGIN CATCH
    PRINT 'FAIL B8a rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM RESERVATION WHERE reservation_id = 1001;
    PRINT 'FAIL B8b billed reservation 1001 deleted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%FK_BILL_RESERVATION%' OR ERROR_MESSAGE() LIKE '%FK_PAYMENT_RESERVATION%'
        PRINT 'PASS B8b billed reservation 1001 kept (NO ACTION): ' + ERROR_MESSAGE();
    ELSE PRINT 'FAIL B8b unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO
