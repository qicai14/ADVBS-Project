# Report assembly checklist (master = OneDrive .docx; not report text)

Four members: M1 Lim Qi Cai, M2 Brosnan, M4 Melvin, M5 Shawn. M3 dropped (lecturer agreed, O1). Keep slot numbers; do not renumber M4/M5.
- [ ] Cover: four rows (name, TP number, slot); delete the M3 and M5 "N/A" placeholder rows. Intake, lecturer, hand-in date 10 January 2027 (D1; scaffold says 3 Jan).
- [ ] Contents: delete 2.5.3, 2.6.3, 3.6.3 (and 2.2 if dropped); update the field (F9) after every change.

| Section | Owner | Source |
|---|---|---|
| 1.1 Case Study Overview, 1.2 Project Scope | Group (Lim, M1) | `report/1-introduction.md` |
| 1.3 Assumptions | Group (Lim) | `report/1-introduction.md` |
| 2.1 ERD (Fig 1 conceptual, Fig 2 EER), 2.3 Logical (Fig 3), 2.4 Denormalisation | Group (Lim) | `report/2-design.md`, SVGs in `design/` |
| 2.2 Entity Descriptions | Group (Lim) | `report/2-design.md` (lines from `design/erd.md` 3a) |
| 2.5.1 / 2.6.1 / 3.3 / 3.4 / 3.5 / 3.6.1 (M1) | Lim Qi Cai | `report/*-M1-*.md` (listed in `report/order.txt`) |
| 2.5.2 / 2.6.2 / 3.3-3.5 / 3.6.2 (M2) | Brosnan | `report/*-M2-*.md` (spec `docs/plans/tickets/M2-spec.md`) |
| 2.5.4 / 2.6.4 / 3.3-3.5 / 3.6.4 (M4) | Melvin | `report/*-M4-*.md` (`M4-spec.md`) |
| 2.5.5 / 2.6.5 / 3.3-3.5 / 3.6.5 (M5) | Shawn | `report/*-M5-*.md` (`M5-spec.md`) |
| 3.1 Tables and referential integrity (+ Fig 4 SSMS diagram) | Group (Lim) | `report/3.1-tables.md`; `sql/01_tables.sql`; not drafted |
| 3.2 Test data | Group (Lim) | `report/3.2-test-data.md`; `sql/02_data.sql` header; not drafted |
| 4 Workload matrix, 5 Conclusion | Group | `report/4-workload-matrix.md`, `report/5-conclusion.md` (M1 input) |
| References, Appendix A | Group (Lim) | `report/6-references.md`, `report/7-appendix-a.md` |

- [ ] Retitle 2.5.x headings to each member's actual strategy (scaffold titles are from Oct; M2 is now "precompute derived data", M5 "horizontal partitioning").
- [ ] Every member section heading carries name and slot. `M#_viva.md` files are never pasted in.
Screenshots
- [ ] All code as SSMS screenshots, never pasted text (Turnitin). No code blocks anywhere.
- [ ] Each query screenshot shows the query text and the results grid with rows; a query without rows reads as wrong.
- [ ] Procedures/triggers: the test data, the call, and the table before and after; one passing and one rejected test.
- [ ] Optimisation (3.3): screenshots from `GSHG_OPT` (STATISTICS IO/TIME and plan, before and after).
- [ ] 3.1: SSMS database diagram (Database Diagrams > New Database Diagram, all tables) of `GSHG`. Caption every figure; label each screenshot "M# Name".
References
- [ ] One merged APA 7 list (alphabetical, hanging indent) from `report/design_citations.json`, `M1_citations.json` and members' lists; dedupe (e.g. one Connolly & Begg 2015 entry).
- [ ] Delete the scaffold's three sample entries unless cited and checked against the ISBN. No lecture slides; no `[CITE Cn]` left.
- [ ] Every in-text citation has an entry and every entry is cited.
Workload matrix and signatures
- [ ] Columns M1, M2, M4, M5 (delete M3, M5 placeholder). Rows as scaffold; fill with what each person did.
- [ ] Signature table: four names, signature, date. ALL four must sign (brief).
Reflections (individual)
- [ ] One per member, own words, own work and integration (brief). Source for M1: `report/reflections/M1-reflection.md`. OPEN: inside the group doc (appendix) or separate Moodle upload; check Moodle.
Files and Moodle upload (one upload per group)
- [ ] `<Group>_GSHG_Documentation.docx` (or PDF) and `<Group>_GSHG_SQL.zip`; ask lecturer if a naming rule exists.
- [ ] Zip: `sql/01_tables.sql`, `02_data.sql`, `04_base_tests.sql`, `sql/opt/*.sql`, every `M#_objects/optimisation/queries/tests.sql`; no `*.todo.sql`. Include run order (README).
- [ ] Appendix A: list the zip's files and run order instead of pasting scripts.
Final checks
- [ ] `scripts/verify.ps1` or `verify.sh` exits 0 on a fresh build; screenshots retaken after the last SQL change.
- [ ] Each of the 28 queries returns rows on the demo data (as-of 19 Oct 2026).
- [ ] Judge run: fresh session grades the full doc against `docs/rubric.md`; fix top items, rerun.
- [ ] Search the doc for `M3`, `[Name]`, `[TP0`, `[CITE`, `[FIGURE`, `[SQL`: zero hits.
- [ ] ERD matches the built database (24 tables, `STAY.hotel_id`).
- [ ] Word count sanity: no limit set; member sections roughly comparable (trim any over ~2x others); design part has no attribute tables or normalisation steps.
- [ ] Times New Roman 12 pt, 1.5 spacing; money as `RM 1,410.00`.
