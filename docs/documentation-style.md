# Documentation style

- APU standard: "The student may choose the font – Times New Roman but the main text must be 10 or 12 point type with line spacing of 1.5." We use Times New Roman 12 pt, 1.5 line spacing.
- Citations and references: APA 7th edition (in-text author–date, alphabetical reference list). Sources are journal articles, conference papers or academic books that can be found on Google Scholar; never cite lecture slides. Each source is verified by DOI or ISBN before use. A claim still needing a source gets a numbered `[CITE Cn]` placeholder.
- Recency (soft rule): prefer sources from the last 5 years. Use an older one only when nothing recent of quality supports the claim, or the claim is about a foundational idea, and note why.
- Diagrams: export Mermaid from `design/erd.md` as SVG; caption every figure and table. The Implementation section also includes the SSMS-generated database diagram (Database Diagrams > New Database Diagram, all tables) of the built database (29 Oct 0:07-0:11).
- Code is shown as SSMS screenshots, never pasted as text (Turnitin similarity; 29 Oct 0:07:39). No code blocks in the report. Label each screenshot with the member's name and slot.
- Every query screenshot shows the query and the returned rows in the SSMS results grid; a query shown without rows is marked as wrong (22 Oct 0:48-0:55; 24 Nov 1:03-1:05). For a procedure or trigger, show the test data and the table before and after.
- The master report is the OneDrive `.docx` (D9); OneDrive holds its version history. Members write their sections in the master directly.
- Lim's sections (and any section drafted for a member) start as Markdown, reviewed in a PR: a member's sections in `M#_*/M#_report.md`, group sections in `report/`. `report/` holds drafts only, not a build pipeline. Import into the master only after Lim approves; `submissions/*.docx` is a local working copy for formatting.
- Design section: the conceptual ERD, the EER fragment, the logical ERD, a short assumptions list and one line per deliberate denormalisation. No data dictionary, attribute tables or normalisation walkthrough (17 Nov tips; D7).
- Each member explains their own constraint, procedure, function and trigger in their own words, with test evidence (SSMS screenshots of the code, the test and the rows before and after).
- Money is Malaysian ringgit, written `RM 1,410.00`.
- Each member's sections are labelled with their name and slot (M1–M5) so individual marks can be traced.

TBD (fill in when confirmed by the lecturer or the APU template): heading numbering, cover page, word limit. The scaffold `.docx` sets 2.54 cm margins.
