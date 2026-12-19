#!/usr/bin/env bash
# check-attribution.sh - fail if commit messages carry AI attribution (AGENTS.md rule).
#   scripts/check-attribution.sh <rev-range>   check commits in a range (CI)
#   scripts/check-attribution.sh --file <msg>  check one message file (commit-msg hook)
set -euo pipefail
pat='(co-authored-by:.*(claude|anthropic|copilot|chatgpt|openai|gemini|codex|noreply@anthropic))|generated (with|by) (claude|ai|copilot|chatgpt)|claude\.ai/code|\[bot\]@users\.noreply|🤖'
if [ "${1:-}" = "--file" ]; then
  if grep -inE "$pat" "$2"; then echo "Commit message carries AI attribution (line above). Remove it."; exit 1; fi
  exit 0
fi
bad=0
for c in $(git rev-list "${1:?rev range}"); do
  if git log -1 --format=%B "$c" | grep -inE "$pat" >/dev/null; then
    echo "AI attribution in commit $(git log -1 --format='%h %s' "$c")"; bad=1
  fi
done
[ $bad -eq 0 ] && echo "No AI attribution in $(git rev-list --count "$1") commit(s)."
exit $bad
