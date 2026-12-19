---
name: report-section
description: Draft or revise a section of the GSHG group report (design, constraints, procedures, functions, triggers, optimisation strategy, queries, reflection) in house style with citation slots. Use when writing report prose or filling citations for this assignment.
---

# Write a report section

The master report is the OneDrive `.docx` (D9). Drafts are Markdown: every section in `report/` (one file per section, in the order of `report/order.txt`; reflections in `report/reflections/`). Read `docs/documentation-style.md` and the brief's wording for the section before writing.

## Steps
1. Gather facts from the repo only: object names, columns, test output from `scripts/verify.sh`, query result grids. A number not in the repo is a question for the owner, not a guess.
2. Write for a marker grading against `docs/rubric.md`: what the object does, which business rule (quote the brief), why this approach over the alternative, and the evidence it works. Use lecture vocabulary (W5, W6, W10 terms) without citing slides.
3. **Explain-it rule:** every paragraph about a member's work must be something that member can say aloud. Short sentences, no claim the code does not support.
4. Citations: APA 7, only from a verified citation file or supplied by Lim. Otherwise put `[CITE Cn]` after the claim and list what each slot must support.
5. Label the section with the owner's name and slot (M1-M5).
6. Design section scope: conceptual ERD, EER fragment, logical ERD, short assumptions list, one line per deliberate denormalisation. No data dictionary, attribute tables or normalisation walkthrough (17 Nov tips).
7. Finish with a quality pass if your tool has one (Claude Code: academic-research-skills Writing Quality Check, then `humanizer` over prose only). Done when every claim is backed by a repo fact or a citation slot, and the word count is reported.

## Gotchas
- Results quoted from queries that use `GETDATE()` drift; quote results from the fixed `@as_of` run.
- Screenshots are taken in SSMS on Windows from the verified data; mark each missing one `[SCREENSHOT: what]`.
- Reflections are personal: draft structure only; the owner writes the content in their own words.
