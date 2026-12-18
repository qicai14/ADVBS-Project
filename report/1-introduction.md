# Group sections: introduction (draft)

Owner: group, compiled by Lim Qi Cai (M1). Markdown draft for import into the OneDrive master report; numbering follows the scaffold `.docx`. Sources: `brief/assignment-brief.md`, `sql/01_tables.sql`, `sql/02_data.sql`, `docs/decisions.md` (O1, D4, D13). Section 1.3 Assumptions is in `report/2-design.md`.

## 1.1 Case Study Overview

Global Stay Hotel Group (GSHG) runs hotels in several countries from its head office in Kuala Lumpur, Malaysia. Rooms fall into categories such as Standard, Deluxe, Family and Suite, and rates vary by hotel, category and night. The test data has four: Kuala Lumpur and Penang (Malaysia), Singapore, and Bangkok (Thailand).

One reservation can cover several rooms, and everyone in a room is recorded. Each room has a maximum occupancy and needs at least one adult aged 18 or over. Children under 12 pay a reduced rate; infants under 2 add no room charge unless they need an extra bed. Optional services such as breakfast or airport transfers are charged per person, per room or per reservation.

A reservation goes from Pending to Confirmed, Checked In and Checked Out, unless it is cancelled or the guest never arrives. A room cannot hold two overlapping active stays or be assigned while under maintenance. Cancelling less than 48 hours before check-in costs the first night's rate, and a guest who misses the hotel's check-in deadline is charged as a no-show under the reservation's rate plan. Payments and refunds are set against the final bill to give the outstanding balance.

## 1.2 Project Scope

The Microsoft SQL Server database covers the six areas in the brief: hotels, rooms, categories and rates; reservations and room assignments; optional services; cancellations, changes and no-shows; check-in, check-out, billing and payments; and room maintenance.

The brief assumes five members; we are four, so with the lecturer's agreement the M3 slot (room rates and optional services) was dropped. Rates and services remain in the design, and their rules (rate periods may not overlap, and each service is charged by its basis) are in the shared base script as group work. Queries xv to xxi are therefore not answered, leaving 28 queries: seven each for M1, M2, M4 and M5.

The objectives are:

1. an ERD and a logical design in third normal form, with each deliberate denormalisation justified (section 2);
2. a different optimisation strategy from each member, explained in section 2.5 and measured in section 3.3 on `GSHG_OPT`, a separate copy of the database with volume data;
3. one constraint, stored procedure, function and trigger per member, each enforcing a business rule (sections 2.6, 3.4 and 3.5);
4. seven queries per member, each shown with the rows it returns (section 3.6).

Section 1.3 lists the assumptions behind the design.
