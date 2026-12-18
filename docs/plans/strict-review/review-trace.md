# Traceability matrix (read-only audit, 18 Dec 2026, branch lim/slot-specs)

Sources read: brief, docs/rubric.md, docs/lecture-tips.md, sql/, M#_* folders, report/, docs/plans/tickets/. Status key: Done = built and evidenced; Specced only = ticket spec exists, no code; Partial; Missing.

| Req id | Requirement | Source line | Owner | Covered by | Status | Risk note |
|---|---|---|---|---|---|---|
| B1 | Groups of 5 (we are 4; M3 dropped) | brief:5 | Group | docs/decisions.md O1; lecture tips 15 Oct 1:28 | Done | Lecturer OK recorded only as paraphrase; keep written evidence |
| B2 | Design, develop, implement solution | brief:7 | Group | sql/01_tables.sql, 02_data.sql | Partial | Base done; 3 of 4 member slots stubs |
| B3 | Implement in MS SQL Server | brief:9 | Group | CLAUDE.md; scripts/verify.sh (SQL Server 2022) | Done | Lowest team engine version unknown (status.md open Q) |
| B4 | Document the solution as per requirements | brief:11 | Group | report/1-introduction.md, 2-design.md, M1_report.md; OneDrive master | Partial | Master .docx scaffold still lists M3; M2/M4/M5 sections not written |
| B5-M1 | Individual personal reflection | brief:13 | M1 | M1_reflection.md (108 lines) | Done | Draft; placement (appendix vs Moodle) open, ASSEMBLY.md |
| B5-M2 | Individual personal reflection | brief:13 | M2 | none | Missing | Individual marks; cannot be written before work exists |
| B5-M4 | Individual personal reflection | brief:13 | M4 | none | Missing | Individual marks; cannot be written before work exists |
| B5-M5 | Individual personal reflection | brief:13 | M5 | none | Missing | Individual marks; cannot be written before work exists |
| B6 | Workload matrix signed by ALL members | brief:15 | Group | ASSEMBLY.md checklist only | Missing | No matrix content; needs 4 signatures; M3 column to delete |
| B7 | Softcopy of documentation and application | brief:17 | Group | submissions/ (scaffold docx only); ASSEMBLY.md zip list | Partial | Zip not assembled; naming rule unasked |
| B8 | Submission 3 Jan 2027 | brief:19 | Group | docs/decisions.md D1 (10 Jan confirmed 18 Dec) | Partial | Brief and lecturer recordings say 3 Jan; 10 Jan rests on Lim's confirmation, no written source |
| B9 | Presentation, all members attend | brief:21 | Group | M1_viva.md; M#-spec viva sections | Partial | Only M1 viva sheet exists; no rehearsal evidence; schedule unknown |
| C1 | No room assigned to overlapping active stays | brief:32 | M1 | M1_objects.sql:300 trg_Stay_NoOverlap, :376; M1_tests.sql (24 PASS) | Done |  |
| C2 | Each occupied room has >=1 adult (18+); child <12 reduced rate; infant <2 free | brief:28 | M2 | M2-spec 2.2/2.5 (fn_AgeCategory, trg_StayOccupant_Rules); 01_tables vw_StayNightCharge:422 | Specced only | Rule lives only in M2 trigger; ages 12-17 category undecided |
| C3 | Extra beds/cots; services per person/room/reservation | brief:28-30 | Base | 01_tables.sql:507 trg_ReservationService_Charge, :573 trg_StayExtra_Stock; 04_base_tests.sql | Done | Former M3 rules, now unowned; viva owner needed |
| C4 | Accessible rooms only if available | brief:30 | M1/M2 | M1 query i shows accessible flag; M2 query xiii specced | Partial | No enforcement object; only reported |
| C5 | Cancel <48h charges first night; change dates/category with price difference | brief:32 | M4 | M4-spec 2.2-2.4 (fn_CancellationCharge, usp_CancelReservation, trg_Stay_LogChange) | Specced only | Core business rule has no code yet |
| C6 | No-show charge | brief:32 | M4 | base NO_SHOW table; M4-spec | Partial | Charge rule 'noshow_charge_pct' only assumption 9 |
| C7 | Final bill: rooms, services, discounts, extras; payments/refunds give outstanding balance | brief:34 | M5 | M5-spec 2.2-2.3 (fn_OutstandingBalance, usp_CheckOutAndBill) | Specced only |  |
| C8 | Maintenance rooms cannot be assigned | brief:34 | M5/M1 | M1 query i excludes; M5-spec 2.4 trg_Stay_BlockMaintenance | Partial | Query side done, enforcement trigger specced only; M1 trg_Stay_NoOverlap may not cover maintenance |
| C9 | Reservation statuses Pending/Confirmed/Checked In/Out/Cancelled | brief:32 | Base | 01_tables.sql CHECK (status); query iii | Done | NoShow extra status is our D6; justify in report |
| D1 | ERD: entities and relationships | brief:56 | Group | design/erd.md, design/erd-v2-*.svg; report/2-design.md 2.1 | Done | Conceptual figure shows bare M:N (lecturer prefers bridge); caption only |
| D2 | Logical design: PK/FK, cardinality, optionality | brief:56 | Group | design/erd-v2-3-logical.svg; report 2.3 | Done | Must match 24 built tables; re-check after M2/M4/M5 change base |
| D3 | 3NF or justified denormalisation | brief:56 | Group | report/2-design.md 2.4 | Done |  |
| D4 | Optimisation strategy documented, one distinct per member, no SQL | brief:58 | M1 | M1_report.md 2.5.1 | Done |  |
| D4-M2 | Optimisation strategy documented (no SQL): precompute derived data (age_category) | brief:58 | M2 | ticket spec only | Specced only | Not in report |
| D4-M4 | Optimisation strategy documented (no SQL): combine 1:1 (options A-C open) | brief:58 | M4 | ticket spec only | Specced only | M4 strategy undecided; not in report |
| D4-M5 | Optimisation strategy documented (no SQL): horizontal partition PAYMENT | brief:58 | M5 | ticket spec only | Specced only | Not in report |
| D5-M1 | One constraint documented and tied to business rule | brief:60 | M1 | M1_report.md 3.4 (CK_STAY_dates, CK_STAY_checkin_room) | Done |  |
| D6-M1 | SP and trigger functional description | brief:60 | M1 | M1_report.md 3.4, 3.5 | Done |  |
| D5-M2 | One constraint documented | brief:60 | M2 | M2-spec 2.1 (CK_GUEST_dob, CK_GUEST_email) | Specced only | Not in report |
| D6-M2 | SP and trigger functional description | brief:60 | M2 | M2-spec 2.4-2.5 | Specced only | Not in report |
| D5-M4 | One constraint documented | brief:60 | M4 | M4-spec 2.1 | Specced only | Not in report |
| D6-M4 | SP and trigger functional description | brief:60 | M4 | M4-spec 2.3-2.4 | Specced only | Not in report |
| D5-M5 | One constraint documented | brief:60 | M5 | M5-spec 2.1 (CK_PAYMENT_amount_type, CK_MAINTENANCE_dates) | Specced only | Not in report |
| D6-M5 | SP and trigger functional description | brief:60 | M5 | M5-spec 2.3-2.4 | Specced only | Not in report |
| I1 | Tables and referential integrity demonstrated | brief:65 | Group | sql/01_tables.sql (every FK explicit ON DELETE/UPDATE); 04_base_tests.sql B8 | Done | SSMS diagram (Fig 4) not captured |
| I2 | Appropriate test data | brief:65 | Group | sql/02_data.sql (488 lines); includes cancellation, no-show, discount, refund inserts | Done | Per-table row counts vs 10-15 guidance unverified; each query returning rows unverified for M2/M4/M5 |
| I3 | Justify mapping/denormalisation | brief:65 | Group | report 2.4; M1_report 2.5.1 | Partial | Only M1 strategy justified in prose |
| I4-M1 | Optimisation implemented with proof | brief:65 | M1 | M1_optimisation.sql (GSHG_OPT); results/optimisation_query_iv.txt | Done | Gain modest (STAY 31 to 27 reads; ROOM_CATEGORY 1690 to 4 is from plan, state honestly); trade-off prose needed |
| I4-M2 | Optimisation implemented in GSHG_OPT with before/after | brief:65 | M2 | no M2_optimisation.sql | Missing |  |
| I4-M4 | Optimisation implemented in GSHG_OPT with before/after | brief:65 | M4 | no M4_optimisation.sql | Missing |  |
| I4-M5 | Optimisation implemented in GSHG_OPT with before/after | brief:65 | M5 | no M5_optimisation.sql | Missing |  |
| I5-M1 | Constraints and triggers implemented, explainable | brief:66 | M1 | M1_objects.sql:29,:47,:82,:106,:300,:376; M1_tests.sql 24 PASS | Done | Zero marks if cannot explain; M1_viva.md covers |
| I5-M2 | Constraint(s) and trigger implemented | brief:66 | M2 | M2_objects.sql is a 20-line stub; M2_tests.todo.sql (starter, skipped) | Missing | Zero marks for trigger not built; fallback cut-off 29 Dec |
| I5-M4 | Constraint(s) and trigger implemented | brief:66 | M4 | M4_objects.sql is a 20-line stub; M4_tests.todo.sql (starter, skipped) | Missing | Zero marks for trigger not built; fallback cut-off 29 Dec |
| I5-M5 | Constraint(s) and trigger implemented | brief:66 | M5 | M5_objects.sql is a 20-line stub; M5_tests.todo.sql (starter, skipped) | Missing | Zero marks for trigger not built; fallback cut-off 29 Dec |
| I6-M1 | T-SQL SP or function used | brief:67 | M1 | M1_objects.sql:158 usp_CreateReservation, :442 fn_AvailableRooms | Done |  |
| I6-M2 | T-SQL SP or function | brief:67 | M2 | spec only: usp_AddOccupant, fn_AgeCategory | Specced only | Must do a task, not SELECT * |
| I6-M4 | T-SQL SP or function | brief:67 | M4 | spec only: usp_CancelReservation, fn_CancellationCharge | Specced only | Must do a task, not SELECT * |
| I6-M5 | T-SQL SP or function | brief:67 | M5 | spec only: usp_CheckOutAndBill, fn_OutstandingBalance | Specced only | Must do a task, not SELECT * |
| Qi | Available rooms (hotel, dates, category; excl. overlap+maintenance) | brief:72-78 | M1 | M1_queries.sql:40; results/M1_queries_output.txt (rows returned) | Done | Report screenshot not yet placed |
| Qii | Confirmed reservations at a hotel | brief:72-78 | M1 | M1_queries.sql:72; results/M1_queries_output.txt (rows returned) | Done | Report screenshot not yet placed |
| Qiii | Every reservation with status text | brief:72-78 | M1 | M1_queries.sql:92; results/M1_queries_output.txt (rows returned) | Done | Report screenshot not yet placed |
| Qiv | Most booked room category in date range | brief:72-78 | M1 | M1_queries.sql:123; results/M1_queries_output.txt (rows returned) | Done | Report screenshot not yet placed |
| Qv | Confirmed count by hotel/category, ROLLUP/CUBE | brief:72-78 | M1 | M1_queries.sql:152; results/M1_queries_output.txt (rows returned) | Done | ROLLUP vs CUBE answer in viva; screenshot pending |
| Qvi | Hotels with no confirmed reservation in a month | brief:72-78 | M1 | M1_queries.sql:174; results/M1_queries_output.txt (rows returned) | Done | Report screenshot not yet placed |
| Qvii | Own query: reservation demand | brief:72-78 | M1 | M1_queries.sql:237; results/M1_queries_output.txt (rows returned) | Done | Report screenshot not yet placed |
| Qviii | Guests with completed-stay count, most frequent first | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Define 'completed' (Glossary TODO) |
| Qix | Names and ages of guests in a reservation and room | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Age computed from dob |
| Qx | Rooms where occupants = max occupancy | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Needs data row at capacity |
| Qxi | Reservations with >=1 child and >=1 adult | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Ages 12-17 handling |
| Qxii | Adults/children/infants per hotel on a date, ROLLUP/CUBE | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Must say ROLLUP vs CUBE |
| Qxiii | Accessible rooms assigned in date range | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Needs accessible-room seed |
| Qxiv | Own query (guests/occupancy) | brief | M2 | M2_queries.sql stub (comment only); M2-spec s3 | Specced only | Needs management rationale |
| Qxxii | Cancelled <48h before check-in with charge | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Must return rows |
| Qxxiii | Original vs revised dates for changes in a month | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Depends on trg_Stay_LogChange / RESERVATION_CHANGE |
| Qxxiv | Guests with >1 cancellation | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Needs seed repeat canceller |
| Qxxv | No-shows per hotel in range, sorted | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Must return rows |
| Qxxvi | Cancellations by hotel and month for a year, ROLLUP/CUBE (7 marks) | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Highest-weighted single query |
| Qxxvii | Hotel with highest cancellation rate; state formula | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Rate definition open |
| Qxxviii | Own query (changes/cancellations/no-shows) | brief | M4 | M4_queries.sql stub (comment only); M4-spec s4 | Specced only | Needs management rationale |
| Qxxix | Room, service, discount, payment, outstanding for a reservation | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | Must match fn_OutstandingBalance |
| Qxxx | Checked-out with outstanding balance | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | Must return rows |
| Qxxxi | Rooms currently under maintenance | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | 'Currently' needs @as_of |
| Qxxxii | Rooms with no completed stays in range | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | Completed stay definition open |
| Qxxxiii | Payments by hotel and method for a month, ROLLUP/CUBE | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | Must say ROLLUP vs CUBE |
| Qxxxiv | Hotel highest revenue completed stays in quarter | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | Revenue definition |
| Qxxxv | Own query (billing/payments/maintenance) | brief | M5 | M5_queries.sql stub (comment only); M5-spec s3 | Specced only | Needs management rationale |
| Q-M3 | Queries xv-xxi (M3) | brief:90-98 | Dropped | n/a (O1) | Done | Out of scope; confirm lecturer accepts 28 queries (unresolved Q6 in lecture-tips) |
| A1 | Design 30%: ER model, constraints, SP, triggers, optimisation | brief:130 | Group | see D rows | Partial |  |
| A2 | Implementation 50% | brief:131 | Group | see I and Q rows | Partial | Largest weight, 3 of 4 slots unbuilt |
| A3 | Presentation 20% | brief:132 | Group | M1_viva.md only | Partial |  |
| R1 | Explain everything; live code change; own laptop runs DB/SP/trigger | rubric:68 | All | M1_viva.md s3 drills; spec drills s5 | Partial | Only M1 rehearsed |
| R2 | Marks individual; weak members marked down | rubric:69 | All | D2 fallback cut-off 29 Dec | Partial | If Lim drafts a fallback, owner still must explain |
| R3 | Every query returns rows | rubric:71 | All | M1 output file; M2/4/5 unverified | Partial | No automated check for all 28 |
| R4 | Design part: ERD only, no data dictionary, no normalisation steps | rubric:72; tips 17Nov | Group | report/2-design.md (2.2 dropped) | Done | Master scaffold 2.2 still to delete |
| R5 | Bridge entities, one/many marks every line, no fan/chasm trap | rubric:72 | Group | erd.md traps section; STAY.hotel_id chasm note | Done |  |
| R6 | Code as screenshots; SSMS database diagram; before/after; name labels | rubric:73 | All | ASSEMBLY.md checklist; M1_report 12 [SCREENSHOT] slots | Missing | No screenshot taken yet for anyone |
| R7 | Optimisation in a separate database, proven faster, trade-off stated | rubric:74 | All | sql/opt/00_create_opt_db.sql, 01_volume_data.sql; M1 only | Partial | M2/M4/M5 would otherwise alter base tables (conflict 1) |
| R8 | Data 10-15 rows/table, varied (<48h cancels, discounts, no-shows, refunds) | rubric:75 | Group | sql/02_data.sql | Partial | Per-table counts not audited |
| R9 | One Word/PDF per group plus zip of .sql via Moodle | rubric:76 | Group | ASSEMBLY.md | Partial | Not assembled; master on OneDrive |
| R10 | Vocabulary: supertype/subtype, disjoint, AFTER vs INSTEAD OF, shared/exclusive lock | rubric:77 | All | erd.md EER section; M1 report names trigger types | Partial | Not in M2/M4/M5 drafts |
| T1 | Each nullable FK has a one-line reason | tips 24 Sep | Group | report 2.3 note on nullable FK (STAY.room_id) | Partial | Not all nullable FKs justified |
| T2 | Each non-obvious table justified (why a table) | tips 24 Nov 1:10 | Group | report 1.3 assumptions; M1 viva | Partial | No per-link-entity sentence yet |
| T3 | Queries plain SELECT/JOIN; query 5 ROLLUP/CUBE with which is better | tips 29 Oct 0:12 | All | M1_queries.sql:152; viva | Partial | Done for M1 only |
| T4 | 7th query has management rationale | tips 24 Nov 1:07 | All | M1 query vii header | Partial | Others unwritten |
| T5 | FK ON DELETE/UPDATE actions, 2+ constraints each | tips 29 Oct 0:02 | All | 01_tables base test B8; specs list 2 constraints each | Partial | M2/M4/M5 not built |
| T6 | Optional: GRANT/REVOKE security (taught, not in brief) | tips 24 Nov | Group | none | Missing | Exam topic; low marking risk |

## Counts by owner and status

| Owner | Done | Specced only | Partial | Missing |
|---|---|---|---|---|
| M1 | 15 | 0 | 0 | 0 |
| M2 | 0 | 12 | 0 | 3 |
| M4 | 0 | 12 | 1 | 3 |
| M5 | 0 | 12 | 0 | 3 |
| Group | 9 | 0 | 13 | 2 |
| Base | 2 | 0 | 0 | 0 |
| All | 0 | 0 | 8 | 1 |
| M1/M2 | 0 | 0 | 1 | 0 |
| M5/M1 | 0 | 0 | 1 | 0 |
| Dropped | 1 | 0 | 0 | 0 |

Total rows: 99. Queries: M1 7/7 Done; M2, M4, M5 21/21 Specced only (stubs, no SQL).

## 10 highest-risk gaps for a top grade

1. M2, M4, M5 implementation is zero: objects files are 20-line stubs, no triggers/procedures/constraints/optimisation (brief:66 gives zero marks for unexplained triggers; 50% weight). Fallback cut-off 29 Dec leaves about 10 days before demo-ready.
2. 21 of 28 queries unwritten; "must return rows" is unverified on base data for M2/M4/M5 (xxii, xxiv, xxv, x, xiii need seed rows).
3. No report screenshots for anyone (rubric:73, lecturer 29 Oct / 24 Nov): code, results, SSMS diagram, before/after; M1 has 12 empty slots.
4. Workload matrix and four signatures missing (brief:15); reflections missing for M2/M4/M5 and placement unresolved.
5. Report sections for M2/M4/M5 (design: constraint, SP, trigger, optimisation; implementation) not drafted; master .docx still lists M3.
6. Optimisation for M2/M4/M5 absent; M4 strategy undecided (options A-C), and any base-table change breaks the "separate database" rule and ERD-matches-system rule.
7. Submission date: brief and recordings say 3 Jan; the 10 Jan hand-in rests on Lim's report of a confirmation with no written source; get it in writing.
8. Business rules with no enforcement: accessible-room assignment, maintenance block (M5 trigger specced only), 48h cancellation charge, adult-per-room; marker will test them live.
9. Former M3 base triggers (rate overlap, service charge, extra-bed stock) have no named explainer; a member must own them for the viva.
10. Viva readiness: only M1 has a viva sheet and live-modify drills; lecturer runs each member's own laptop and asks for code changes; M1 optimisation gain also needs honest trade-off wording (STAY reads 31 to 27 only).
