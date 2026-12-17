@AGENTS.md

## Claude Code only
- Subagents in `.claude/agents/` fill the roles above: `chore` (finder, Haiku), `doc-writer` (writer), `citation-researcher` (citation checker, one per group of `[CITE Cn]` slots, in parallel), `sql-tester` (runs verify and reports), `judge` (fresh-context grading against `docs/rubric.md`). Design, SQL logic and reviewing results stay in the main session.
- Brief a subagent with pointers (ticket, slot, paths, save location), not pasted content.
- Plugins `academic-research-skills` and `humanizer` are enabled in `.claude/settings.json`; doc-writer uses them. Other tools do without them.
- Skills: edit `.agents/skills/`, never `.claude/skills/` (a generated copy).
