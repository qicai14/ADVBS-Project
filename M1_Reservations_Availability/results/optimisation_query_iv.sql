/* M1 W10 evidence: query iv before (joins RESERVATION) and after (reads STAY.hotel_id).
   Run after 01, 02, 03 and M1_objects.sql. Output: optimisation_query_iv.txt */
USE GSHG;
SET NOCOUNT ON;
DECLARE @hotel_id INT = 1, @from_date DATE = '2026-01-01', @to_date DATE = '2026-12-31';
PRINT '--- BEFORE (normalised: joins RESERVATION for hotel_id) ---';
SET STATISTICS IO ON;
SELECT TOP (1) WITH TIES rc.category_name, COUNT(*) AS rooms_booked
FROM STAY s
JOIN RESERVATION r ON r.reservation_id = s.reservation_id
JOIN ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE r.hotel_id = @hotel_id
  AND CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name
ORDER BY COUNT(*) DESC;
SET STATISTICS IO OFF;
PRINT '--- AFTER (reads STAY.hotel_id, M1 W10 copy) ---';
SET STATISTICS IO ON;
SELECT TOP (1) WITH TIES rc.category_name, COUNT(*) AS rooms_booked
FROM STAY s
JOIN ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE s.hotel_id = @hotel_id
  AND CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name
ORDER BY COUNT(*) DESC;
SET STATISTICS IO OFF;
PRINT '--- Same comparison over the whole history (2024-01-01 to 2026-12-31) ---';
SET @from_date = '2024-01-01';
SET STATISTICS IO ON;
SELECT TOP (1) WITH TIES rc.category_name, COUNT(*) AS rooms_booked
FROM STAY s
JOIN RESERVATION r ON r.reservation_id = s.reservation_id
JOIN ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE r.hotel_id = @hotel_id
  AND CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name
ORDER BY COUNT(*) DESC;
SELECT TOP (1) WITH TIES rc.category_name, COUNT(*) AS rooms_booked
FROM STAY s
JOIN ROOM_CATEGORY rc ON rc.category_id = s.category_id
WHERE s.hotel_id = @hotel_id
  AND CAST(s.scheduled_checkin AS DATE) <= @to_date
  AND CAST(s.scheduled_checkout AS DATE) > @from_date
GROUP BY rc.category_name
ORDER BY COUNT(*) DESC;
SET STATISTICS IO OFF;
