/* =====================================================================
   M4_queries.sql  -  Changes, cancellations and no-shows
   Owner: M4 <name> (<TP number>) - Changes, cancellations and no-shows
   Run after sql/01_tables.sql and sql/02_data.sql.
   Spec: docs/plans/tickets/M4-spec.md (v2 design). Stub only: not implemented yet.
   One block per query; put parameters in DECLARE at the top of each block.
   ===================================================================== */

USE GSHG;
GO

-- xxii. List reservations cancelled less than 48 hours before scheduled check-in, showing the applicable cancellation charge.


-- xxiii. Show the original and revised stay dates for reservations changed during a specified month.


-- xxiv. Find guests who have cancelled more than one reservation.


-- xxv. Show the number of no-shows recorded at each hotel during a specified date range, sorted from highest to lowest.


-- xxvi. Show cancellation counts by hotel and month for a specified year, including hotel subtotals and a grand total. Use ROLLUP or CUBE. (7 marks)


-- xxvii. Identify the hotel with the highest cancellation rate for a specified year. State clearly how the rate is calculated.


-- xxviii. Develop one additional query that provides useful information about reservation changes, cancellations, or no-shows.

