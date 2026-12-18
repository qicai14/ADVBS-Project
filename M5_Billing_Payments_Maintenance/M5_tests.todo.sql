/* =====================================================================
   M5_tests.todo.sql  -  starter acceptance tests for M5 (written first)
   Owner: M5 Shawn - Billing, payments and maintenance
   Spec: docs/plans/tickets/M5-spec.md (object names, inputs, messages).
   The maintenance trigger has no GETDATE(): it compares the job's own dates
   with the stay's dates (agrees with M1 fn_AvailableRooms at @as_of 2026-10-19).

   These tests FAIL (or the batch errors) until M5_objects.sql exists.
   scripts/verify.sh only runs files named *_tests.sql, so this .todo
   file is skipped and cannot break CI. When your objects are ready:
     git mv M5_Billing_Payments_Maintenance/M5_tests.todo.sql M5_Billing_Payments_Maintenance/M5_tests.sql
   (replacing the stub), run scripts/verify.sh (or verify.ps1), and fix
   your objects until every line prints PASS.

   Run on the base GSHG (demo data, no volume rows) after sql/01_tables.sql,
   sql/02_data.sql,
   M1_objects.sql and M5_objects.sql. Each test runs in its own
   transaction and is always rolled back. Every test prints PASS or FAIL.
   Outstanding balance (design/erd.md assumption 8):
     bill total (room + services + extras + additional charges - discounts;
     0 before check-out) + cancellation charge + no-show charge
     - payments + refunds. Negative = deposit held.
   ===================================================================== */

USE GSHG;
GO
SET NOCOUNT ON;
GO

/* ---------- Test 1: constraint rejects a zero or negative payment ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO PAYMENT (reservation_id, amount, method, pay_type) VALUES (1019, -50.00, N'Cash', N'Payment');
    PRINT 'FAIL 1  negative payment accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%CK_PAYMENT%'
        PRINT 'PASS 1  CK_PAYMENT rejected a negative amount';
    ELSE
        PRINT 'FAIL 1  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 2: constraint rejects an unknown payment type ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO PAYMENT (reservation_id, amount, method, pay_type) VALUES (1019, 50.00, N'Cash', N'Chargeback');
    PRINT 'FAIL 2  unknown pay_type accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%CK_PAYMENT%'
        PRINT 'PASS 2  CK_PAYMENT rejected an unknown pay_type';
    ELSE
        PRINT 'FAIL 2  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 3: maintenance cannot be expected to end before it starts ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO MAINTENANCE (room_id, start_date, expected_end_date, reason)
    VALUES (1, '2027-05-10', '2027-05-01', N'Backwards dates');
    PRINT 'FAIL 3  expected end before start accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%CK_MAINTENANCE_dates%'
        PRINT 'PASS 3  CK_MAINTENANCE_dates rejected expected end before start';
    ELSE
        PRINT 'FAIL 3  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 4: a valid payment and refund are accepted ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO PAYMENT (reservation_id, amount, method, pay_type) VALUES
        (1019, 50.00, N'Cash', N'Payment'),
        (1019, 20.00, N'Cash', N'Refund');
    PRINT 'PASS 4  valid payment and refund accepted';
END TRY
BEGIN CATCH
    PRINT 'FAIL 4  rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 5: fn_OutstandingBalance on the seed scenarios ----------
   1002 owes 200.00; 1017 owes 146.00; 1003 overpaid then refunded = 0;
   1016 no-show prepaid in full = 0; 1011 late cancellation paid = 0;
   1019 confirmed with a 200.00 deposit = -200.00 (deposit held). */
BEGIN TRY
    DECLARE @ok INT = 0;
    IF dbo.fn_OutstandingBalance(1002) = 200.00  SET @ok += 1;
    IF dbo.fn_OutstandingBalance(1017) = 146.00  SET @ok += 1;
    IF dbo.fn_OutstandingBalance(1003) = 0.00    SET @ok += 1;
    IF dbo.fn_OutstandingBalance(1016) = 0.00    SET @ok += 1;
    IF dbo.fn_OutstandingBalance(1011) = 0.00    SET @ok += 1;
    IF dbo.fn_OutstandingBalance(1019) = -200.00 SET @ok += 1;
    IF @ok = 6 PRINT 'PASS 5  fn_OutstandingBalance right on 6 seed reservations';
    ELSE PRINT 'FAIL 5  fn_OutstandingBalance: only ' + CAST(@ok AS VARCHAR(2)) + ' of 6 right';
END TRY
BEGIN CATCH
    PRINT 'FAIL 5  fn_OutstandingBalance raised: ' + ERROR_MESSAGE();
END CATCH;
GO

/* ---------- Test 6: check-out bills rooms, services, additional charges and discounts ----------
   Reservation 1009 (KL room 102, 17-21 Oct 2026, two adults):
   rooms 4 x 275.00 = 1100.00; valet parking 120.00; plus, added here,
   a 40.00 minibar charge and a 55.00 loyalty discount.
   Bill = 1100 + 120 + 0 + 40 - 55 = 1205.00; paid 300.00 -> balance 905.00. */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO ADDITIONAL_CHARGE (reservation_id, stay_id, description, amount, charged_at)
    VALUES (1009, 5010, N'Minibar', 40.00, '2026-10-20 22:00');
    INSERT INTO RESERVATION_DISCOUNT (reservation_id, discount_id, discount_amount, applied_at)
    VALUES (1009, 2, 55.00, '2026-10-21 10:30');

    DECLARE @balance DECIMAL(10,2), @rc INT;
    EXEC @rc = usp_CheckOutAndBill @reservation_id = 1009, @checkout_at = '2026-10-21 11:00',
                                   @balance = @balance OUTPUT;
    IF @rc = 0 AND @balance = 905.00
       AND EXISTS (SELECT 1 FROM BILL WHERE reservation_id = 1009
                     AND room_charge = 1100.00 AND service_charge = 120.00 AND extra_charge = 0.00
                     AND additional_charge = 40.00 AND discount = 55.00)
       AND (SELECT status FROM RESERVATION WHERE reservation_id = 1009) = N'Checked Out'
       AND (SELECT actual_checkout FROM STAY WHERE stay_id = 5010) = '2026-10-21 11:00'
        PRINT 'PASS 6  1009 checked out: bill RM 1205.00, balance RM 905.00';
    ELSE
        PRINT 'FAIL 6  check-out 1009: rc=' + ISNULL(CAST(@rc AS VARCHAR(5)), 'NULL')
            + ' balance=' + ISNULL(CAST(@balance AS VARCHAR(20)), 'NULL');
END TRY
BEGIN CATCH
    PRINT 'FAIL 6  raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 7: check-out with nothing paid ----------
   Reservation 1010 (Singapore, Corporate, 2 nights x 445.50) -> 891.00. */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @balance DECIMAL(10,2);
    EXEC usp_CheckOutAndBill @reservation_id = 1010, @checkout_at = '2026-10-20 11:00',
                             @balance = @balance OUTPUT;
    IF @balance = 891.00
        PRINT 'PASS 7  1010 checked out: balance RM 891.00';
    ELSE
        PRINT 'FAIL 7  check-out 1010: balance=' + ISNULL(CAST(@balance AS VARCHAR(20)), 'NULL');
END TRY
BEGIN CATCH
    PRINT 'FAIL 7  raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 8: a reservation that is not checked in cannot be checked out ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @balance DECIMAL(10,2);
    EXEC usp_CheckOutAndBill @reservation_id = 1019, @checkout_at = '2027-02-14 11:00',
                             @balance = @balance OUTPUT;
    PRINT 'FAIL 8  confirmed (not checked-in) reservation was checked out';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_MESSAGE() LIKE '%not checked in%'
       AND NOT EXISTS (SELECT 1 FROM BILL WHERE reservation_id = 1019)
        PRINT 'PASS 8  not checked in: rejected, no bill: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 8  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 9: a reservation cannot be billed twice ---------- */
DECLARE @bills INT = (SELECT COUNT(*) FROM BILL);
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @balance DECIMAL(10,2);
    EXEC usp_CheckOutAndBill @reservation_id = 1001, @checkout_at = '2026-10-19 11:00',
                             @balance = @balance OUTPUT;
    PRINT 'FAIL 9  checked-out reservation billed again';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_MESSAGE() LIKE '%not checked in%' AND (SELECT COUNT(*) FROM BILL) = @bills
        PRINT 'PASS 9  second check-out rejected, bill count unchanged';
    ELSE
        PRINT 'FAIL 9  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 10: trigger rejects assigning a room inside a maintenance period ----------
   Room 401 (room_id 6) has planned maintenance 1-20 Feb 2027;
   stay 5021 is 14-16 Feb 2027. */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET room_id = 6 WHERE stay_id = 5021;
    PRINT 'FAIL 10 room under planned maintenance was assigned';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%maintenance%'
        PRINT 'PASS 10 planned maintenance blocks the room: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 10 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 11: a room with no maintenance can be assigned ----------
   Stay 5023 (1-4 Mar 2027) moves from room 101 to room 102. */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET room_id = 2 WHERE stay_id = 5023;
    PRINT 'PASS 11 room without maintenance assigned';
END TRY
BEGIN CATCH
    PRINT 'FAIL 11 rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 12: a new stay inside a maintenance period is rejected (INSERT path) ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY (reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout)
    VALUES (1021, 6, 4, '2027-02-18 14:00', '2027-02-21 12:00');
    PRINT 'FAIL 12 new stay in a room under maintenance accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%maintenance%'
        PRINT 'PASS 12 insert during maintenance rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 12 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 13: actual end date wins over expected end date ----------
   Room 301 Penang (room_id 9): expected end 15 Jan 2026, actually
   finished 18 Jan 2026. A stay on 16-17 Jan 2026 is still blocked. */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY (reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout)
    VALUES (1022, 9, 3, '2026-01-16 14:00', '2026-01-17 12:00');
    PRINT 'FAIL 13 stay during an overrun maintenance accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%maintenance%'
        PRINT 'PASS 13 overrun maintenance (actual end) blocks the room';
    ELSE
        PRINT 'FAIL 13 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 14: an open job blocks its room until its expected end ----------
   Room 202 KL (room_id 4): open since 10 Oct 2026, expected end 30 Oct
   2026, no actual end. A stay on 20-22 Oct 2026 is inside the job and is
   rejected. The trigger uses the job's own dates only (no GETDATE), the
   same window M1's fn_AvailableRooms gives with @as_of = 2026-10-19. */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY (reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout)
    VALUES (1021, 4, 2, '2026-10-20 14:00', '2026-10-22 12:00');
    PRINT 'FAIL 14 stay inside room 202 open maintenance accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%maintenance%'
        PRINT 'PASS 14 open maintenance blocks room 202 until its expected end';
    ELSE
        PRINT 'FAIL 14 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 15: after the expected end the room is accepted (no clock, no open-ended block) ----------
   Stay 5023 (1-4 Mar 2027) moves to room 202, after the 30 Oct 2026
   expected end. M1's fn_AvailableRooms at @as_of 2026-10-19 also lists it
   free then, so trigger and function agree whatever day the demo runs. */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET room_id = 4 WHERE stay_id = 5023;
    PRINT 'PASS 15 room 202 accepted after its expected end date';
END TRY
BEGIN CATCH
    PRINT 'FAIL 15 rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* The partition check (PAYMENT split into year tables, Lab 9 style) is in
   M5_optimisation.sql and runs in GSHG_OPT (D13); base PAYMENT is unchanged. */
