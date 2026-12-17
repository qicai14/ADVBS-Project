#!/usr/bin/env bash
# sync-skills.sh - copy .agents/skills (the source) into .claude/skills.
# Claude Code reads only .claude/skills; Copilot, Antigravity and Codex read
# .agents/skills. Real copies, no symlinks (Windows checkouts break symlinks).
#   scripts/sync-skills.sh          copy
#   scripts/sync-skills.sh --check  exit 1 if the copies differ (CI)
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "${1:-}" = "--check" ]; then
  if diff -r .agents/skills .claude/skills; then
    echo "skills in sync"
  else
    echo "SKILLS OUT OF SYNC: edit .agents/skills, then run scripts/sync-skills.sh (or .ps1)"
    exit 1
  fi
  exit 0
fi
rm -rf .claude/skills
mkdir -p .claude
cp -R .agents/skills .claude/skills
echo "copied .agents/skills -> .claude/skills"
