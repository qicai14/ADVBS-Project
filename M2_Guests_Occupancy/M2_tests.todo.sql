/* =====================================================================
   M2_tests.todo.sql  -  starter acceptance tests for M2 (written first)
   Owner: M2 Brosnan - Guests and room occupancy
   Spec: docs/plans/tickets/M2-spec.md (object names, inputs, messages).

   These tests FAIL (or the batch errors) until M2_objects.sql exists.
   scripts/verify.sh only runs files named *_tests.sql, so this .todo
   file is skipped and cannot break CI. When your objects are ready:
     git mv M2_Guests_Occupancy/M2_tests.todo.sql M2_Guests_Occupancy/M2_tests.sql
   (replacing the stub), run scripts/verify.sh (or verify.ps1), and fix
   your objects until every line prints PASS. Change a test only if the
   spec changes; add your own tests at the end.

   Run after sql/01_tables.sql, sql/02_data.sql, sql/03_volume_data.sql,
   M1_objects.sql and M2_objects.sql. Each test runs in its own
   transaction and is always rolled back. Every test prints PASS or FAIL.
   Ages are whole years on the stay's check-in date (GLOSSARY.md).
   ===================================================================== */

USE GSHG;
GO
SET NOCOUNT ON;
GO

/* ---------- Test 1: constraint rejects a date of birth in the future ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO GUEST (full_name, dob) VALUES (N'Future Guest', DATEADD(DAY, 1, CAST(GETDATE() AS DATE)));
    PRINT 'FAIL 1  future date of birth was accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%CK_GUEST_dob%'
        PRINT 'PASS 1  CK_GUEST_dob rejected a future date of birth';
    ELSE
        PRINT 'FAIL 1  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 2: constraint accepts a real date of birth ---------- */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO GUEST (full_name, dob, email) VALUES (N'Valid Guest', '1990-01-01', N'valid@example.com');
    PRINT 'PASS 2  valid date of birth accepted';
END TRY
BEGIN CATCH
    PRINT 'FAIL 2  valid guest rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 3: fn_AgeCategory gets the birthday boundaries right ----------
   DATEDIFF(YEAR, ...) would get the first two wrong (it counts year
   boundaries, not birthdays).
   guest 4  born 2014-06-01, on 2026-01-10 -> 11 -> Child (not 12)
   guest 5  born 2024-11-20, on 2026-01-10 ->  1 -> Infant (not 2)
   guest 16 born 2008-10-17, on 2026-10-17 -> 18 today -> Adult
   guest 9  born 2010-08-15, on 2026-03-05 -> 15 -> Teen */
BEGIN TRY
    DECLARE @ok INT = 0;
    IF dbo.fn_AgeCategory('2014-06-01', '2026-01-10') = N'Child'  SET @ok += 1;
    IF dbo.fn_AgeCategory('2024-11-20', '2026-01-10') = N'Infant' SET @ok += 1;
    IF dbo.fn_AgeCategory('2008-10-17', '2026-10-17') = N'Adult'  SET @ok += 1;
    IF dbo.fn_AgeCategory('2010-08-15', '2026-03-05') = N'Teen'   SET @ok += 1;
    IF @ok = 4 PRINT 'PASS 3  fn_AgeCategory: child, infant, adult-on-birthday and teen boundaries';
    ELSE PRINT 'FAIL 3  fn_AgeCategory: only ' + CAST(@ok AS VARCHAR(2)) + ' of 4 cases right';
END TRY
BEGIN CATCH
    PRINT 'FAIL 3  fn_AgeCategory raised: ' + ERROR_MESSAGE();
END CATCH;
GO

/* ---------- Test 4: optimisation column is filled for existing occupants ----------
   M2_objects.sql adds STAY_OCCUPANT.age_category and backfills it. */
BEGIN TRY
    DECLARE @ok INT = 0;
    SELECT @ok = COUNT(*)
    FROM   STAY_OCCUPANT
    WHERE  (stay_id = 5002 AND guest_id = 4  AND age_category = N'Child')
       OR  (stay_id = 5002 AND guest_id = 5  AND age_category = N'Infant')
       OR  (stay_id = 5004 AND guest_id = 9  AND age_category = N'Teen')
       OR  (stay_id = 5010 AND guest_id = 16 AND age_category = N'Adult');
    IF @ok = 4 AND NOT EXISTS (SELECT 1 FROM STAY_OCCUPANT WHERE age_category IS NULL)
        PRINT 'PASS 4  age_category backfilled for every occupant';
    ELSE
        PRINT 'FAIL 4  age_category: ' + CAST(@ok AS VARCHAR(2)) + ' of 4 sample rows right, or some rows NULL';
END TRY
BEGIN CATCH
    PRINT 'FAIL 4  raised: ' + ERROR_MESSAGE();
END CATCH;
GO

/* ---------- Test 5: usp_AddOccupant adds a child to a room with an adult ----------
   Stay 5024 (reservation 1022, Penang room 201, max 2) holds adult guest
   29. Guest 26 (born 2016-08-01) is 10 on 20 Feb 2027 -> Child. */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @cat NVARCHAR(10), @rc INT;
    EXEC @rc = usp_AddOccupant @stay_id = 5024, @guest_id = 26, @age_category = @cat OUTPUT;
    IF @rc = 0 AND @cat = N'Child'
       AND EXISTS (SELECT 1 FROM STAY_OCCUPANT WHERE stay_id = 5024 AND guest_id = 26 AND age_category = N'Child')
        PRINT 'PASS 5  usp_AddOccupant added guest 26 as Child';
    ELSE
        PRINT 'FAIL 5  usp_AddOccupant: rc=' + ISNULL(CAST(@rc AS VARCHAR(5)), 'NULL') + ' category=' + ISNULL(@cat, 'NULL');
END TRY
BEGIN CATCH
    PRINT 'FAIL 5  usp_AddOccupant raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 6: usp_AddOccupant rejects a stay that is not active ----------
   Stay 5012 belongs to cancelled reservation 1011. Nothing is saved. */
DECLARE @before INT = (SELECT COUNT(*) FROM STAY_OCCUPANT);
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @cat NVARCHAR(10);
    EXEC usp_AddOccupant @stay_id = 5012, @guest_id = 6, @age_category = @cat OUTPUT;
    PRINT 'FAIL 6  occupant added to a cancelled stay';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_MESSAGE() LIKE '%not active%' AND (SELECT COUNT(*) FROM STAY_OCCUPANT) = @before
        PRINT 'PASS 6  cancelled stay rejected, nothing saved: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 6  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 7: trigger rejects going over maximum occupancy ----------
   Stay 5001 (KL room 201, max 2) already has guests 1 and 2. */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY_OCCUPANT (stay_id, guest_id) VALUES (5001, 6);
    PRINT 'FAIL 7  third occupant in a 2-person room was accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%maximum occupancy%'
        PRINT 'PASS 7  over-occupancy rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 7  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 8: trigger rejects removing the only adult ----------
   Stay 5002: guest 3 (adult), guest 4 (child), guest 5 (infant). */
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM STAY_OCCUPANT WHERE stay_id = 5002 AND guest_id = 3;
    PRINT 'FAIL 8  child and infant left without an adult';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%adult%'
        PRINT 'PASS 8  removing the only adult rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 8  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 9: a teenager is not the required adult ----------
   Stay 5004: guest 8 (adult), guest 9 (15), guest 10 (10). */
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM STAY_OCCUPANT WHERE stay_id = 5004 AND guest_id = 8;
    PRINT 'FAIL 9  room left with a 15-year-old as the only "adult"';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%adult%'
        PRINT 'PASS 9  teen-only room rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 9  unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 10: 18 on the check-in day counts as an adult ----------
   Stay 5010 checks in 17 Oct 2026; guest 16 turns 18 that day. */
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM STAY_OCCUPANT WHERE stay_id = 5010 AND guest_id = 15;
    PRINT 'PASS 10 guest who turns 18 on check-in day accepted as the adult';
END TRY
BEGIN CATCH
    PRINT 'FAIL 10 rejected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 11: multi-row insert is checked as a whole ----------
   Stay 5024 (max 2) has 1 occupant; adding 2 in one statement makes 3. */
DECLARE @before INT = (SELECT COUNT(*) FROM STAY_OCCUPANT);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY_OCCUPANT (stay_id, guest_id) VALUES (5024, 6), (5024, 7);
    PRINT 'FAIL 11 two extra occupants in one statement were accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_MESSAGE() LIKE '%maximum occupancy%' AND (SELECT COUNT(*) FROM STAY_OCCUPANT) = @before
        PRINT 'PASS 11 whole multi-row insert rejected';
    ELSE
        PRINT 'FAIL 11 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 12: a direct INSERT (not through the procedure) still gets age_category ----------
   Guest 27 (born 2020-12-25) is 6 on 20 Feb 2027 -> Child. */
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO STAY_OCCUPANT (stay_id, guest_id) VALUES (5024, 27);
    IF (SELECT age_category FROM STAY_OCCUPANT WHERE stay_id = 5024 AND guest_id = 27) = N'Child'
        PRINT 'PASS 12 trigger filled age_category on a direct insert';
    ELSE
        PRINT 'FAIL 12 age_category not filled on a direct insert';
END TRY
BEGIN CATCH
    PRINT 'FAIL 12 raised: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

/* ---------- Test 13: a child cannot be the first person in a room ----------
   A new, empty stay on reservation 1021; the first occupant is a child. */
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @stay INT;
    INSERT INTO STAY (reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout)
    VALUES (1021, NULL, 1, '2027-03-01 14:00', '2027-03-04 12:00');
    SET @stay = SCOPE_IDENTITY();
    INSERT INTO STAY_OCCUPANT (stay_id, guest_id) VALUES (@stay, 26);
    PRINT 'FAIL 13 child alone in a room was accepted';
END TRY
BEGIN CATCH
    IF ERROR_MESSAGE() LIKE '%adult%'
        PRINT 'PASS 13 child alone in a room rejected: ' + ERROR_MESSAGE();
    ELSE
        PRINT 'FAIL 13 unexpected: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO
