/* =====================================================================
   M1_optimisation.sql  -  M1 W10 strategy, simulated in GSHG_OPT (D13)
   Owner: M1 Lim Qi Cai - Reservations and room availability
   Run after sql/opt/00_create_opt_db.sql and sql/opt/01_volume_data.sql.
   Output kept in results/optimisation_query_iv.txt.

   Strategy (W10 "duplicating FK attributes in a 1:* relationship"):
   RESERVATION 1:* STAY. hotel_id is copied from RESERVATION into STAY so
   the frequent query "most booked room category per hotel" (M1 query iv)
   reads STAY alone instead of joining RESERVATION.
   Gain : one join and the RESERVATION reads disappear from the query.
   Loss : redundancy; the copy must be kept equal to RESERVATION.hotel_id
          (the two sync triggers below), which costs an extra write on
          every STAY insert and every hotel move.

   Steps: BEFORE (normalised, joins RESERVATION) -> apply the strategy
   (column, FK, backfill, sync triggers) -> AFTER (reads STAY.hotel_id).
   The base GSHG gets the same column from M1_objects.sql, where it is
   also the direct STAY-HOTEL relationship that removes the chasm trap
   (design/erd.md); this file only simulates and measures the gain.
   Rerunnable: removes the strategy first, so BEFORE is always normalised.
   ===================================================================== */

USE GSHG_OPT;
GO
SET NOCOUNT ON;
GO

/* ---------- 0. Back to the normalised design (rerun safety) ---------- */
DROP TRIGGER IF EXISTS trg_Stay_SyncHotel;
DROP TRIGGER IF EXISTS trg_Reservation_SyncStayHotel;
ALTER TABLE STAY DROP CONSTRAINT IF EXISTS FK_STAY_HOTEL;
GO
IF COL_LENGTH('dbo.STAY', 'hotel_id') IS NOT NULL
    ALTER TABLE STAY DROP COLUMN hotel_id;
GO

-- region: opt-before
/* ---------- 1. BEFORE: normalised, joins RESERVATION for hotel_id ---------- */
DECLARE @hotel_id INT = 1, @from_date DATE = '2024-01-01', @to_date DATE = '2026-12-31';
PRINT '--- BEFORE (normalised: joins RESERVATION for hotel_id), 2024-01-01 to 2026-12-31 ---';
SET STATISTICS IO, TIME ON;
SELECT TOP (1) WITH TIES rc.category_name, COUNT(*) AS rooms_booked
FROM   STAY s
JOIN   RESERVATION r    ON r.reservation_id = s.reservation_id
JOIN   ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE  r.hotel_id = @hotel_id
  AND  CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND  CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name
ORDER BY COUNT(*) DESC;
SET STATISTICS IO, TIME OFF;
GO
-- endregion: opt-before

/* ---------- 2. Apply the strategy ---------- */
ALTER TABLE STAY ADD hotel_id INT NULL;
GO
ALTER TABLE STAY ADD CONSTRAINT FK_STAY_HOTEL FOREIGN KEY (hotel_id) REFERENCES HOTEL (hotel_id)
    ON DELETE NO ACTION ON UPDATE NO ACTION;
GO
UPDATE s
SET    s.hotel_id = r.hotel_id
FROM   STAY s
JOIN   RESERVATION r ON r.reservation_id = s.reservation_id;
GO
-- Same sync triggers as M1_objects.sql: the cost side of the strategy.
CREATE OR ALTER TRIGGER trg_Stay_SyncHotel
ON STAY
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;
    UPDATE s
    SET    s.hotel_id = r.hotel_id
    FROM   STAY s
    JOIN   inserted i    ON i.stay_id = s.stay_id
    JOIN   RESERVATION r ON r.reservation_id = s.reservation_id
    WHERE  s.hotel_id IS NULL OR s.hotel_id <> r.hotel_id;
END;
GO
CREATE OR ALTER TRIGGER trg_Reservation_SyncStayHotel
ON RESERVATION
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(hotel_id) RETURN;
    UPDATE s
    SET    s.hotel_id = i.hotel_id
    FROM   STAY s
    JOIN   inserted i ON i.reservation_id = s.reservation_id
    WHERE  s.hotel_id IS NULL OR s.hotel_id <> i.hotel_id;
END;
GO

-- region: opt-after
/* ---------- 3. AFTER: reads STAY.hotel_id, no join to RESERVATION ---------- */
DECLARE @hotel_id INT = 1, @from_date DATE = '2024-01-01', @to_date DATE = '2026-12-31';
PRINT '--- AFTER (reads STAY.hotel_id, M1 W10 copy), same period ---';
SET STATISTICS IO, TIME ON;
SELECT TOP (1) WITH TIES rc.category_name, COUNT(*) AS rooms_booked
FROM   STAY s
JOIN   ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE  s.hotel_id = @hotel_id
  AND  CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND  CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name
ORDER BY COUNT(*) DESC;
SET STATISTICS IO, TIME OFF;
GO

/* ---------- 4. Checks: same answer, copy in sync ---------- */
DECLARE @hotel_id INT = 1, @from_date DATE = '2024-01-01', @to_date DATE = '2026-12-31';
DECLARE @before TABLE (category_name NVARCHAR(50), n INT);
DECLARE @after  TABLE (category_name NVARCHAR(50), n INT);
INSERT INTO @before
SELECT rc.category_name, COUNT(*) FROM STAY s
JOIN RESERVATION r ON r.reservation_id = s.reservation_id
JOIN ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE r.hotel_id = @hotel_id AND CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name;
INSERT INTO @after
SELECT rc.category_name, COUNT(*) FROM STAY s
JOIN ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE s.hotel_id = @hotel_id AND CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name;
IF NOT EXISTS (SELECT * FROM @before EXCEPT SELECT * FROM @after)
   AND NOT EXISTS (SELECT * FROM @after EXCEPT SELECT * FROM @before)
    PRINT 'PASS O1a before and after give the same counts per category';
ELSE PRINT 'FAIL O1a before and after differ';
DECLARE @stays INT = (SELECT COUNT(*) FROM STAY);
IF @stays >= 1000
    PRINT 'PASS O1b GSHG_OPT holds the volume data (' + CAST(@stays AS VARCHAR(10)) + ' stays)';
ELSE PRINT 'FAIL O1b GSHG_OPT has no volume data; run sql/opt/01_volume_data.sql';
IF NOT EXISTS (SELECT 1 FROM STAY s JOIN RESERVATION r ON r.reservation_id = s.reservation_id
               WHERE s.hotel_id IS NULL OR s.hotel_id <> r.hotel_id)
    PRINT 'PASS O1c STAY.hotel_id equals RESERVATION.hotel_id on every stay';
ELSE PRINT 'FAIL O1c STAY.hotel_id out of sync';
GO
-- endregion: opt-after
