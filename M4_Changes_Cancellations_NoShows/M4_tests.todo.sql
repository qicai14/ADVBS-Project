/* =====================================================================
   M4_tests.todo.sql  -  starter acceptance tests for M4 (written first)
   Owner: M4 Melvin - Changes, cancellations and no-shows
   Spec: docs/plans/tickets/M4-spec.md (object names, inputs, messages).

   These tests FAIL (or the batch errors) until M4_objects.sql exists.
   scripts/verify.sh only runs files named *_tests.sql, so this .todo
   file is skipped and cannot break CI. When your objects are ready:
     git mv M4_Changes_Cancellations_NoShows/M4_tests.todo.sql M4_Changes_Cancellations_NoShows/M4_tests.sql
   (replacing the stub), run scripts/verify.sh (or verify.ps1), and fix
   your objects until every line prints PASS. The optimisation is not
   tested here: it lives in the separate database GSHG_OPT (D13), checked
   by M4_optimisation.sql.

   Run on the base GSHG (demo data, no volume rows) after sql/01_tables.sql,
   sql/02_data.sql,
   M1_objects.sql and M4_objects.sql. Each test runs in its own
   transaction and is always rolled back. Every test prints PASS or FAIL.
   Rates used (period from 2026-07-01, Flexible plan, KL):
   Standard 275.00, Deluxe 418.00, Family 572.00, Suite 990.00 per night.
   ===================================================================== */

USE GSHG;
GO
SET NOCOUNT ON;
GO

/* ---------- Test 1: constraint rejects an unknown status ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE RESERVATION SET status = N'Unknown' WHERE reservation_id = 1021;
    PRINT 'FAIL 1  unknown status accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%CK_RESERVATION_status%'
        PRINT 'PASS 1  CK_RESERVATION_status rejected an unknown status';
    ELSE
        PRINT 'FAIL 1  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 2: constraint accepts a listed status ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE RESERVATION SET status = N'Confirmed' WHERE reservation_id = 1021;
    PRINT 'PASS 2  listed status accepted (Pending -> Confirmed)';
END TRY
BEGIN CATCH
    PRINT 'FAIL 2  rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 3: fn_CancellationCharge applies the 48-hour rule ----------
   Reservation 1019 checks in 10 Feb 2027 14:00; first night 418.00.
   18 h before -> 418.00; exactly 48 h before -> 0.00 (not "less than");
   a month before -> 0.00. */
BEGIN TRY
    DECLARE @ok INT = 0;
    IF dbo.fn_CancellationCharge(1019, '2027-02-09 20:00') = 418.00 SET @ok += 1;
    IF dbo.fn_CancellationCharge(1019, '2027-02-08 14:00') = 0.00   SET @ok += 1;
    IF dbo.fn_CancellationCharge(1019, '2027-01-05 10:00') = 0.00   SET @ok += 1;
    IF @ok = 3 PRINT 'PASS 3  fn_CancellationCharge: late, exactly 48 h and early';
    ELSE PRINT 'FAIL 3  fn_CancellationCharge: only ' + CAST(@ok AS VARCHAR(2)) + ' of 3 cases right';
END TRY
BEGIN CATCH
    PRINT 'FAIL 3  fn_CancellationCharge raised: ' + ERROR_MESSAGE();
END CATCH;
GO

/* ---------- Test 4: late cancellation is charged the first night ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @charge DECIMAL(10,2), @rc INT;
    EXEC @rc = usp_CancelReservation @reservation_id = 1019, @cancelled_at = '2027-02-09 20:00',
                                     @charge = @charge OUTPUT;
    IF @rc = 0 AND @charge = 418.00
       AND (SELECT status FROM RESERVATION WHERE reservation_id = 1019) = N'Cancelled'
       AND (SELECT charge_amount FROM CANCELLATION WHERE reservation_id = 1019) = 418.00
        PRINT 'PASS 4  late cancellation of 1019 charged RM 418.00';
    ELSE
        PRINT 'FAIL 4  late cancellation: rc=' + ISNULL(CAST(@rc AS VARCHAR(5)), 'NULL')
            + ' charge=' + ISNULL(CAST(@charge AS VARCHAR(20)), 'NULL');
END TRY
BEGIN CATCH
    PRINT 'FAIL 4  raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 5: early cancellation is free ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @charge DECIMAL(10,2);
    EXEC usp_CancelReservation @reservation_id = 1020, @cancelled_at = '2027-01-05 10:00',
                               @charge = @charge OUTPUT;
    IF @charge = 0.00
       AND (SELECT charge_amount FROM CANCELLATION WHERE reservation_id = 1020) = 0.00
        PRINT 'PASS 5  early cancellation of 1020 recorded with no charge';
    ELSE
        PRINT 'FAIL 5  early cancellation: charge=' + ISNULL(CAST(@charge AS VARCHAR(20)), 'NULL');
END TRY
BEGIN CATCH
    PRINT 'FAIL 5  raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 6: a checked-out reservation cannot be cancelled ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @charge DECIMAL(10,2);
    EXEC usp_CancelReservation @reservation_id = 1001, @cancelled_at = '2026-10-19 10:00',
                               @charge = @charge OUTPUT;
    PRINT 'FAIL 6  checked-out reservation was cancelled';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_MESSAGE() LIKE '%cannot be cancelled%'
       AND NOT EXISTS (SELECT 1 FROM CANCELLATION WHERE reservation_id = 1001)
       AND (SELECT status FROM RESERVATION WHERE reservation_id = 1001) = N'Checked Out'
        PRINT 'PASS 6  checked-out reservation rejected, nothing changed: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 6  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 7: no cancelling after the check-in time (that is a no-show) ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @charge DECIMAL(10,2);
    EXEC usp_CancelReservation @reservation_id = 1019, @cancelled_at = '2027-02-10 15:00',
                               @charge = @charge OUTPUT;
    PRINT 'FAIL 7  cancellation after check-in time was accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_MESSAGE() LIKE '%cannot be cancelled%'
       AND NOT EXISTS (SELECT 1 FROM CANCELLATION WHERE reservation_id = 1019)
        PRINT 'PASS 7  cancellation after check-in time rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 7  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 8: trigger logs a date change and re-prices the nights ----------
   Stay 5022 (reservation 1021, Family, 1-4 Mar 2027, 3 nights at 572.00)
   is extended by one night: +572.00, 4 nights. */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @before INT = (SELECT COUNT(*) FROM RESERVATION_CHANGE);
    UPDATE STAY SET scheduled_checkout = '2027-03-05 12:00' WHERE stay_id = 5022;
    IF (SELECT COUNT(*) FROM RESERVATION_CHANGE) = @before + 1
       AND EXISTS (SELECT 1 FROM RESERVATION_CHANGE
                   WHERE stay_id = 5022
                     AND old_checkout = '2027-03-04 12:00' AND new_checkout = '2027-03-05 12:00'
                     AND old_category_id = 3 AND new_category_id = 3
                     AND price_difference = 572.00)
       AND (SELECT COUNT(*) FROM STAY_NIGHT WHERE stay_id = 5022) = 4
        PRINT 'PASS 8  date change logged (+RM 572.00) and nights re-priced';
    ELSE
        PRINT 'FAIL 8  date change: log row or nights wrong';
END TRY
BEGIN CATCH
    PRINT 'FAIL 8  raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 9: trigger logs a category change with the price difference ----------
   Stay 5022 Family -> Suite: 3 x (990.00 - 572.00) = 1254.00. */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET category_id = 4 WHERE stay_id = 5022;
    IF EXISTS (SELECT 1 FROM RESERVATION_CHANGE
               WHERE stay_id = 5022 AND old_category_id = 3 AND new_category_id = 4
                 AND price_difference = 1254.00)
       AND (SELECT SUM(rate_charged) FROM STAY_NIGHT WHERE stay_id = 5022) = 2970.00
        PRINT 'PASS 9  category change logged (+RM 1254.00) and nights re-priced';
    ELSE
        PRINT 'FAIL 9  category change: log row or nights wrong';
END TRY
BEGIN CATCH
    PRINT 'FAIL 9  raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 10: an update that changes no date or category is not logged ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @before INT = (SELECT COUNT(*) FROM RESERVATION_CHANGE);
    UPDATE STAY SET accessible_requested = 1 WHERE stay_id = 5022;
    IF (SELECT COUNT(*) FROM RESERVATION_CHANGE) = @before
        PRINT 'PASS 10 unrelated update not logged';
    ELSE
        PRINT 'FAIL 10 unrelated update wrote a change row';
END TRY
BEGIN CATCH
    PRINT 'FAIL 10 raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 11: a finished stay cannot be changed ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET scheduled_checkout = '2025-12-05 12:00' WHERE stay_id = 5001;   -- 1001 is Checked Out
    PRINT 'FAIL 11 change to a checked-out stay accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%cannot be changed%'
        PRINT 'PASS 11 change to a checked-out stay rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 11 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 12: new dates with no room rate are rejected ----------
   Rates end on 31 Dec 2027. */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET scheduled_checkin = '2028-01-10 14:00', scheduled_checkout = '2028-01-12 12:00'
    WHERE stay_id = 5022;
    PRINT 'FAIL 12 change to dates with no rate accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%no rate%'
        PRINT 'PASS 12 change to dates with no rate rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 12 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 13: multi-row change logs one row per stay ----------
   5022 (Family) and 5023 (Standard, room 101) each gain a night:
   +572.00 and +275.00. */
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE STAY SET scheduled_checkout = DATEADD(DAY, 1, scheduled_checkout) WHERE stay_id IN (5022, 5023);
    IF (SELECT COUNT(*) FROM RESERVATION_CHANGE
        WHERE (stay_id = 5022 AND price_difference = 572.00)
           OR (stay_id = 5023 AND price_difference = 275.00)) = 2
        PRINT 'PASS 13 two-stay update logged as two change rows';
    ELSE
        PRINT 'FAIL 13 multi-row change not logged per stay';
END TRY
BEGIN CATCH
    PRINT 'FAIL 13 raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 14: second constraint rejects a change that changes nothing ----------
   CK_RESERVATION_CHANGE_real: new check-out after new check-in, and at
   least one of dates or category differs. */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO RESERVATION_CHANGE (stay_id, old_category_id, new_category_id, old_checkin, old_checkout,
                                    new_checkin, new_checkout, price_difference)
    VALUES (5022, 3, 3, '2027-03-01 14:00', '2027-03-04 12:00', '2027-03-01 14:00', '2027-03-04 12:00', 0);
    PRINT 'FAIL 14 no-op change row accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%CK_RESERVATION_CHANGE%'
        PRINT 'PASS 14 no-op change rejected by CK_RESERVATION_CHANGE_real';
    ELSE
        PRINT 'FAIL 14 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 15: the existing logged changes satisfy the constraint ---------- */
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_RESERVATION_CHANGE_real' AND is_not_trusted = 0)
   AND (SELECT COUNT(*) FROM RESERVATION_CHANGE) >= 1
    PRINT 'PASS 15 CK_RESERVATION_CHANGE_real is trusted (WITH CHECK) over the seed changes';
ELSE
    PRINT 'FAIL 15 CK_RESERVATION_CHANGE_real missing or not checked against existing rows';
GO
