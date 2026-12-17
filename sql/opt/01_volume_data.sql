/* =====================================================================
   opt/01_volume_data.sql  -  generated booking history for GSHG_OPT
   Owner: Lim Qi Cai (shared base script, group work; only Lim edits it)
   Run after sql/opt/00_create_opt_db.sql. Loads GSHG_OPT only (D13);
   the base GSHG keeps the 10-20 row demo data the lecturer asked for.

   Why: the scenario data in 02_data.sql has 25 stays, too few to show
   any difference in an optimisation before/after comparison (W10,
   Lab 9-10: SET STATISTICS IO/TIME). This script adds about two years of
   completed stays so execution plans and logical reads mean something.

   Deterministic: no RAND() or NEWID(); every run gives the same rows.
   Kept apart from the scenario rows so every 02_data.sql scenario still
   gives the same answer:
   - Dates 1 Jan 2024 to 26 Nov 2025 only (before the first scenario
     stay), no services, one adult occupant per room.
   - Outcomes (design v2, EER subtypes D6): about 87% 'Checked Out' and
     fully paid, about 10% 'Cancelled' (status + CANCELLATION row) and
     about 3% 'NoShow' (status + NO_SHOW row). The outcome comes from a
     fixed hash of the slot number, so it is spread over hotels and
     months and the same on every run. Cancelled/no-show reservations
     keep their STAY and STAY_NIGHT rows (as the scenario ones do, so
     the charge basis is the booked nights) but have no actual
     check-in/out and no BILL.
       Cancellation charge: first night's rate_charged when cancelled
       less than 48 h before check-in, else 0 (brief rule, as 02_data).
       No-show charge: rate plan noshow_charge_pct of the booked room
       charge. Charges are paid in full when above 0.
   - Idempotent: the script first deletes any rows it generated earlier
     (guests 101-2100, reservations 2001-4000, stays 10001+).
   - Each generated guest books once, so guest 1 keeps the most stays.
   - No maintenance in this period; no room is double-booked: each room
     gets at most one stay per 4-day slot and a stay lasts 1-3 nights.
   IDs: guests 101+, reservations 2001+, stays 10001+.
   ===================================================================== */

USE GSHG_OPT;
GO
SET NOCOUNT ON;

IF OBJECT_ID('tempdb..#slot') IS NOT NULL DROP TABLE #slot;

/* ---------- Clean-up of an earlier run (children first) ---------- */
DELETE FROM PAYMENT        WHERE reservation_id BETWEEN 2001 AND 4000;
DELETE FROM BILL           WHERE reservation_id BETWEEN 2001 AND 4000;
DELETE FROM CANCELLATION   WHERE reservation_id BETWEEN 2001 AND 4000;
DELETE FROM NO_SHOW        WHERE reservation_id BETWEEN 2001 AND 4000;
DELETE FROM STAY_OCCUPANT  WHERE stay_id >= 10001;
DELETE FROM STAY_NIGHT     WHERE stay_id >= 10001;
DELETE FROM STAY           WHERE stay_id >= 10001;
DELETE FROM RESERVATION    WHERE reservation_id BETWEEN 2001 AND 4000;
DELETE FROM GUEST          WHERE guest_id BETWEEN 101 AND 2100;

-- One row per (room, 4-day slot) that gets a booking; 1 in 5 slots stays empty.
WITH n AS (
    SELECT a.d + 10 * b.d + 100 * c.d AS k
    FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) a (d)
    CROSS JOIN (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) b (d)
    CROSS JOIN (VALUES (0),(1)) c (d)
)
SELECT ROW_NUMBER() OVER (ORDER BY n.k, rm.room_id) AS seq,
       rm.room_id, rm.hotel_id, rm.category_id,
       DATEADD(DAY, 4 * n.k, CAST('2024-01-01' AS DATE)) AS checkin_date,
       1 + (rm.room_id * 7 + n.k * 3) % 3               AS nights,
       0                                                AS outcome   -- 0 = completed, 1 = cancelled, 2 = no-show
INTO   #slot
FROM   n
CROSS JOIN ROOM rm
WHERE  n.k <= 173
  AND  (rm.room_id + n.k) % 5 <> 0;

-- Outcome: hash of the slot number; 0-9 -> cancelled (10%), 10-12 -> no-show (3%).
UPDATE #slot
SET    outcome = CASE WHEN (seq * 37 + (seq / 100) * 17) % 100 < 10 THEN 1
                      WHEN (seq * 37 + (seq / 100) * 17) % 100 < 13 THEN 2
                      ELSE 0 END;

/* ---------- Guests: one per generated reservation ---------- */
SET IDENTITY_INSERT GUEST ON;
INSERT INTO GUEST (guest_id, full_name, dob, email, phone)
SELECT 100 + s.seq,
       f.first_name + N' ' + l.last_name,
       DATEADD(DAY, -((s.seq * 37) % 15000), CAST('2000-01-01' AS DATE)),    -- adults, born 1958-1999
       N'guest' + CAST(100 + s.seq AS NVARCHAR(10)) + N'@example.com',
       N'+6011' + RIGHT(N'0000000' + CAST(s.seq AS NVARCHAR(10)), 7)
FROM   #slot s
JOIN   (VALUES (0,N'Aiman'),(1,N'Mei Ling'),(2,N'Ravi'),(3,N'Siti'),(4,N'Jason'),(5,N'Nur'),(6,N'Kavitha'),
               (7,N'Wei Jie'),(8,N'Hannah'),(9,N'Arif'),(10,N'Chloe'),(11,N'Daniel'),(12,N'Farah'),(13,N'Ganesh'),
               (14,N'Hui Wen'),(15,N'Imran'),(16,N'Jia Hui'),(17,N'Kelvin'),(18,N'Lakshmi'),(19,N'Marcus'),
               (20,N'Nadia'),(21,N'Oliver'),(22,N'Pei Shan'),(23,N'Qistina'),(24,N'Rizal'),(25,N'Sophia'),
               (26,N'Thomas'),(27,N'Umairah'),(28,N'Vincent'),(29,N'Wan Ying'),(30,N'Xavier'),(31,N'Yasmin'),
               (32,N'Zul'),(33,N'Amelia'),(34,N'Bryan'),(35,N'Charmaine'),(36,N'Dev'),(37,N'Elaine'),
               (38,N'Faizal'),(39,N'Grace')) f (i, first_name)
       ON f.i = (s.seq - 1) % 40
JOIN   (VALUES (0,N'Abdullah'),(1,N'Tan'),(2,N'Lim'),(3,N'Wong'),(4,N'Lee'),(5,N'Ng'),(6,N'Chong'),(7,N'Raj'),
               (8,N'Kumar'),(9,N'Ismail'),(10,N'Hassan'),(11,N'Yusof'),(12,N'Ong'),(13,N'Goh'),(14,N'Teo'),
               (15,N'Chan'),(16,N'Low'),(17,N'Khoo'),(18,N'Pillai'),(19,N'Nair'),(20,N'Smith'),(21,N'Brown'),
               (22,N'Wilson'),(23,N'Taylor'),(24,N'Sato'),(25,N'Suzuki'),(26,N'Kim'),(27,N'Park'),(28,N'Nguyen'),
               (29,N'Tran'),(30,N'Somsak'),(31,N'Chaiyaporn'),(32,N'Santos'),(33,N'Reyes'),(34,N'Garcia'),
               (35,N'Muller'),(36,N'Rossi'),(37,N'Dubois'),(38,N'Haddad'),(39,N'Rahman'),(40,N'Aziz'),
               (41,N'Osman'),(42,N'Salleh'),(43,N'Yeoh'),(44,N'Foo'),(45,N'Liew'),(46,N'Choo'),(47,N'Tay'),
               (48,N'Leong'),(49,N'Hamid')) l (i, last_name)
       ON l.i = ((s.seq - 1) / 40) % 50;
SET IDENTITY_INSERT GUEST OFF;

/* ---------- Reservations and stays ---------- */
SET IDENTITY_INSERT RESERVATION ON;
INSERT INTO RESERVATION (reservation_id, hotel_id, booker_id, rate_plan_id, status, created_at)
SELECT 2000 + s.seq, s.hotel_id, 100 + s.seq, 1 + s.seq % 3,
       CASE s.outcome WHEN 1 THEN N'Cancelled' WHEN 2 THEN N'NoShow' ELSE N'Checked Out' END,
       DATEADD(HOUR, 10, CAST(DATEADD(DAY, -(7 + s.seq % 30), s.checkin_date) AS DATETIME2(0)))
FROM   #slot s;
SET IDENTITY_INSERT RESERVATION OFF;

SET IDENTITY_INSERT STAY ON;
INSERT INTO STAY (stay_id, reservation_id, room_id, category_id, scheduled_checkin, scheduled_checkout,
                  actual_checkin, actual_checkout, accessible_requested)
SELECT 10000 + s.seq, 2000 + s.seq, s.room_id, s.category_id,
       DATEADD(HOUR, 14, CAST(s.checkin_date AS DATETIME2(0))),
       DATEADD(HOUR, 12, CAST(DATEADD(DAY, s.nights, s.checkin_date) AS DATETIME2(0))),
       CASE WHEN s.outcome = 0 THEN DATEADD(MINUTE, 14 * 60 + s.seq % 180, CAST(s.checkin_date AS DATETIME2(0))) END,
       CASE WHEN s.outcome = 0 THEN DATEADD(HOUR, 11, CAST(DATEADD(DAY, s.nights, s.checkin_date) AS DATETIME2(0))) END,
       0
FROM   #slot s;
SET IDENTITY_INSERT STAY OFF;

INSERT INTO STAY_NIGHT (stay_id, night_date, rate_charged)
SELECT 10000 + s.seq, d.night_date, rr.nightly_rate
FROM   #slot s
CROSS APPLY (SELECT DATEADD(DAY, t.n, s.checkin_date) AS night_date
             FROM (VALUES (0),(1),(2)) t (n) WHERE t.n < s.nights) d
JOIN   ROOM_RATE rr ON rr.hotel_id = s.hotel_id
                   AND rr.category_id = s.category_id
                   AND rr.rate_plan_id = 1 + s.seq % 3
                   AND d.night_date BETWEEN rr.start_date AND rr.end_date;

INSERT INTO STAY_OCCUPANT (stay_id, guest_id)
SELECT 10000 + s.seq, 100 + s.seq FROM #slot s;

/* ---------- Cancellations and no-shows ---------- */
-- Subtype rows are written after RESERVATION.status is set (FK on reservation_id, status).
-- Cancelled 6-100 h before check-in (always after the booking, made 7+ days ahead);
-- under 48 h = first night charged (hours 6, 20, 30, 47), else free (50, 72, 100).
INSERT INTO CANCELLATION (reservation_id, cancelled_at, charge_amount)
SELECT 2000 + s.seq, c.cancelled_at,
       CASE WHEN c.cancelled_at > DATEADD(HOUR, -48, c.checkin_dt)
            THEN (SELECT TOP (1) sn.rate_charged FROM STAY_NIGHT sn
                  WHERE sn.stay_id = 10000 + s.seq ORDER BY sn.night_date)
            ELSE 0 END
FROM   #slot s
CROSS APPLY (SELECT DATEADD(HOUR, 14, CAST(s.checkin_date AS DATETIME2(0))) AS checkin_dt) k
CROSS APPLY (SELECT DATEADD(HOUR, -CHOOSE(1 + (s.seq / 3) % 7, 6, 20, 30, 47, 50, 72, 100), k.checkin_dt) AS cancelled_at,
                    k.checkin_dt) c
WHERE  s.outcome = 1;

-- No-show recorded at 22:00 on the check-in date; charge = plan's noshow_charge_pct of the booked room charge.
INSERT INTO NO_SHOW (reservation_id, recorded_at, charge_amount)
SELECT 2000 + s.seq,
       DATEADD(HOUR, 22, CAST(s.checkin_date AS DATETIME2(0))),
       CAST(ROUND(rp.noshow_charge_pct / 100 *
            (SELECT SUM(sn.rate_charged) FROM STAY_NIGHT sn WHERE sn.stay_id = 10000 + s.seq), 2) AS DECIMAL(10,2))
FROM   #slot s
JOIN   RATE_PLAN rp ON rp.rate_plan_id = 1 + s.seq % 3
WHERE  s.outcome = 2;

/* ---------- Bills and payments (settled in full at check-out) ---------- */
INSERT INTO BILL (reservation_id, room_charge, service_charge, extra_charge, additional_charge, discount, issued_at)
SELECT 2000 + s.seq,
       (SELECT SUM(sn.rate_charged) FROM STAY_NIGHT sn WHERE sn.stay_id = 10000 + s.seq),
       0, 0, 0, 0,
       DATEADD(HOUR, 11, CAST(DATEADD(DAY, s.nights, s.checkin_date) AS DATETIME2(0)))
FROM   #slot s
WHERE  s.outcome = 0;

INSERT INTO PAYMENT (reservation_id, amount, method, pay_type, paid_at)
SELECT b.reservation_id, b.room_charge,
       CASE b.reservation_id % 4 WHEN 0 THEN N'Credit Card' WHEN 1 THEN N'Cash'
                                 WHEN 2 THEN N'Bank Transfer' ELSE N'E-Wallet' END,
       N'Payment', b.issued_at
FROM   BILL b
WHERE  b.reservation_id > 2000;

-- Cancellation and no-show charges, paid when due (no bill is issued for them).
INSERT INTO PAYMENT (reservation_id, amount, method, pay_type, paid_at)
SELECT x.reservation_id, x.charge_amount,
       CASE x.reservation_id % 4 WHEN 0 THEN N'Credit Card' WHEN 1 THEN N'Cash'
                                 WHEN 2 THEN N'Bank Transfer' ELSE N'E-Wallet' END,
       N'Payment', x.at
FROM  (SELECT reservation_id, charge_amount, cancelled_at AS at FROM CANCELLATION WHERE reservation_id > 2000
       UNION ALL
       SELECT reservation_id, charge_amount, recorded_at FROM NO_SHOW WHERE reservation_id > 2000) x
WHERE x.charge_amount > 0;

DROP TABLE #slot;
GO

-- Quick check: generated volume.
SELECT COUNT(DISTINCT s.reservation_id) AS generated_reservations,
       COUNT(*)                         AS generated_room_nights
FROM   STAY s
JOIN   STAY_NIGHT sn ON sn.stay_id = s.stay_id
WHERE  s.stay_id >= 10001;

SELECT status, COUNT(*) AS generated_reservations
FROM   RESERVATION
WHERE  reservation_id BETWEEN 2001 AND 4000
GROUP BY status ORDER BY status;
GO
