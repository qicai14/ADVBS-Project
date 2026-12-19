#!/usr/bin/env bash
# build-report.sh - build build/GSHG-report.docx (and the reflections) from report/*.md.
# Options: --text (SQL regions and results as text instead of screenshots: a review draft),
#          --strict (exit 1 on any missing screenshot, result, figure, [CITE] slot or TODO).
# Needs pandoc and uv. Details: scripts/build_report.py.
set -euo pipefail
cd "$(dirname "$0")/.."
exec uv run -q --script scripts/build_report.py "$@"
