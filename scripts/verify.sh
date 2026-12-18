#!/usr/bin/env bash
# verify.sh - rebuild the GSHG database and run every member's tests.
# Exit 0 only if every script ran without an error and no test printed FAIL.
# Builds both databases (D13): the base GSHG (demo data) and, when sql/opt/
# exists, the optimisation copy GSHG_OPT (volume data, M#_optimisation.sql).
#
# Uses the SQL Server container from docker-compose.yml (gshg-sql). The SA
# password is read inside the container from its own MSSQL_SA_PASSWORD, so
# it is never printed or passed on a command line.
#   GSHG_SQL_CONTAINER  container to use (CI sets it to the service container)
#   GSHG_ENV_FILE       .env with MSSQL_SA_PASSWORD, only needed to create the container
# Windows twin: scripts/verify.ps1
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
CONTAINER="${GSHG_SQL_CONTAINER:-gshg-sql}"
LOG_DIR="${TMPDIR:-/tmp}/gshg-verify"
mkdir -p "$LOG_DIR"

say() { printf '%s\n' "$*"; }
die() { say "VERIFY FAILED: $*"; exit 1; }

# ---- 1. Static checks -------------------------------------------------------
shopt -s nullglob
nonascii="$(perl -ne 'if (/[^\x00-\x7F]/) { print "$ARGV\n"; close ARGV }' sql/*.sql sql/opt/*.sql M*_*/*.sql)"
[ -z "$nonascii" ] || die "non-ASCII characters in: $nonascii (docs/sql-conventions.md)"

# ---- 2. Make sure SQL Server is up ------------------------------------------
state="$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null || echo missing)"
if [ "$state" = "missing" ]; then
  env_file="${GSHG_ENV_FILE:-$ROOT/.env}"
  if [ ! -f "$env_file" ]; then
    # In a git worktree, fall back to the main checkout's .env.
    main_root="$(cd "$(git rev-parse --git-common-dir)/.." && pwd)"
    env_file="$main_root/.env"
  fi
  [ -f "$env_file" ] || die "no container '$CONTAINER' and no .env with MSSQL_SA_PASSWORD"
  say "Starting SQL Server (docker compose up -d) ..."
  docker compose --env-file "$env_file" up -d >/dev/null
elif [ "$state" = "false" ]; then
  say "Starting container $CONTAINER ..."
  docker start "$CONTAINER" >/dev/null
fi

sqlcmd() {  # reads T-SQL on stdin
  docker exec -i "$CONTAINER" bash -c \
    'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" exec /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C -b -I -h -1 -i /dev/stdin'
}

for i in $(seq 1 60); do
  if echo "SELECT 1" | sqlcmd >/dev/null 2>&1; then break; fi
  [ "$i" -eq 60 ] && die "SQL Server in '$CONTAINER' not ready after 180 s"
  sleep 3
done

# ---- 3. Run the scripts in order --------------------------------------------
# A member file that holds only comments, USE and GO is a stub and is skipped.
is_stub() {
  perl -0777 -ne 's{/\*.*?\*/}{}gs; s{--[^\n]*}{}g; s{\bUSE\s+\w+\s*;?}{}gi; s{^\s*GO\s*$}{}gmi; exit(/\S/ ? 1 : 0)' "$1"
}

# Order: base GSHG (01, 02); then GSHG_OPT, copied from that fresh base before
# any member object (sql/opt/00 refuses otherwise), its volume data and each
# member's optimisation; then member objects, base tests and member tests on GSHG.
# Starter tests named M#_tests.todo.sql do not match *_tests.sql, so they never run.
files=(sql/01_tables.sql sql/02_data.sql)
add() {
  for f in "$@"; do
    [ -f "$f" ] || continue
    if is_stub "$f"; then say "skip  $f (stub)"; else files+=("$f"); fi
  done
}
if [ -f sql/opt/00_create_opt_db.sql ]; then
  add sql/opt/[0-9][0-9]_*.sql M*_*/M*_optimisation.sql
fi
add M1_*/M1_objects.sql M[2-9]_*/M*_objects.sql sql/04_base_tests.sql M*_*/M*_tests.sql

failed=0
for f in "${files[@]}"; do
  log="$LOG_DIR/$(basename "$f" .sql).log"
  rc=0
  sqlcmd < "$f" > "$log" 2>&1 || rc=$?
  pass=$(grep -c '^PASS' "$log" || true)
  fail=$(grep -c '^FAIL' "$log" || true)
  errs=$(grep -cE '^Msg [0-9]+, Level (1[1-9]|2[0-5])' "$log" || true)
  status="ok"
  if [ "$rc" -ne 0 ] || [ "$fail" -gt 0 ] || [ "$errs" -gt 0 ]; then status="FAILED"; fi
  case "$f" in *_tests.sql) [ "$pass" -gt 0 ] || status="FAILED (no PASS lines)";; esac
  printf '%-8s %-50s PASS=%s FAIL=%s errors=%s\n' "$status" "$f" "$pass" "$fail" "$errs"
  if [ "$status" != "ok" ]; then
    failed=1
    grep -E '^(FAIL|Msg |Sqlcmd: Error)' -A2 "$log" | head -20 | sed 's/^/    /'
  fi
done

[ "$failed" -eq 0 ] || die "see the lines above; full logs in $LOG_DIR"
say "VERIFY OK: ${#files[@]} scripts ran clean."
