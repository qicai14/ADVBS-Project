# <Slot> <short title>

Owner slot: M#  (owner name)
Blocked by: #<issue> or "none"
Touches: `M#_*/M#_objects.sql`, `M#_*/M#_tests.sql`  (no two open tickets share a file)

## What
One paragraph: the business rule from the brief (quote the line) and the object that enforces it.

## Acceptance tests
Each is a numbered block in `M#_tests.sql` that prints `PASS n` or `FAIL n`; `scripts/verify.sh` must exit 0.
- [ ] T1 valid case succeeds: <input> -> <expected rows / values>
- [ ] T2 rule violation is rejected: <input> -> error contains "<text>", nothing saved

## Done when
- [ ] Acceptance tests pass in CI.
- [ ] `gshg-sql-review` pass with no blocking findings.
- [ ] Report section drafted (`report-section` skill) and viva sheet written.

## Notes
Lecture: W<n>. Decisions: D<n>. Glossary terms used:
