#!/usr/bin/env bash
# suppression-ratchet: lint suppressions may go down, never up.
#
# Agents copy what they read, suppressions included, so one `eslint-disable` spreads.
# This counts suppression markers per tracked file and compares them with a committed
# baseline. A file may drop below its baseline; no file may rise above it, and a file
# missing from the baseline may hold none.
#
#   scripts/suppression-ratchet.sh            check (pre-push and CI run this)
#   scripts/suppression-ratchet.sh --update   rewrite the baseline to today's counts
#
# Run --update only to lock in a decrease, or with a reviewer's yes for a real exception.
# Exclude generated or vendored paths with RATCHET_EXCLUDE (space-separated git pathspecs).
set -euo pipefail

BASELINE=".suppression-baseline"
PATTERN='eslint-disable|@ts-ignore|@ts-expect-error|@ts-nocheck|biome-ignore|oxlint-disable|# *noqa|type: *ignore|pyright: *ignore|pylint: *disable|# *nosec|#!?\[allow\(|//nolint|shellcheck disable|@SuppressWarnings|NOLINT'

# Resolve this script's repo path before changing directory, so it never counts itself.
self="$(git ls-files --full-name -- "$0" 2>/dev/null || true)"
cd "$(git rev-parse --show-toplevel)"

excludes=(":(exclude)$BASELINE" ":(exclude,glob)**/node_modules/**" ":(exclude,glob)**/vendor/**"
  ":(exclude,glob)**/dist/**" ":(exclude,glob)**/*.min.js" ":(exclude,glob)**/*.lock" ":(exclude,glob)**/*-lock.*")
[ -n "$self" ] && excludes+=(":(exclude)$self")
# Word splitting is the point here: RATCHET_EXCLUDE is a space-separated list.
# shellcheck disable=SC2206
for p in ${RATCHET_EXCLUDE:-}; do excludes+=(":(exclude,glob)$p"); done

# "path<TAB>count", sorted. git grep exits 1 when nothing matches, which is a clean state.
current="$(git grep -cIE "$PATTERN" -- . "${excludes[@]}" 2>/dev/null \
  | awk '{ n = $0; sub(/.*:/, "", n); p = $0; sub(/:[0-9]+$/, "", p); print p "\t" n }' \
  | LC_ALL=C sort || true)"

if [ "${1:-}" = "--update" ]; then
  {
    echo "# suppression-ratchet baseline: path<TAB>count. Lower numbers are progress."
    [ -n "$current" ] && printf '%s\n' "$current"
  } > "$BASELINE"
  total="$(printf '%s\n' "$current" | awk -F'\t' 'NF == 2 { s += $2 } END { print s + 0 }')"
  echo "suppression-ratchet: baseline written ($total suppressions). Commit $BASELINE."
  exit 0
fi

if [ ! -f "$BASELINE" ]; then
  echo "suppression-ratchet: no $BASELINE. Run '$0 --update' once and commit it." >&2
  exit 1
fi

printf '%s\n' "$current" | awk -F'\t' -v base="$BASELINE" '
  BEGIN {
    while ((getline line < base) > 0) {
      if (line ~ /^#/ || line == "") continue
      split(line, f, "\t"); allowed[f[1]] = f[2] + 0
    }
  }
  NF == 2 {
    seen[$1] = 1; now = $2 + 0; was = ($1 in allowed) ? allowed[$1] : 0
    if (now > was) { printf "  %s: %d -> %d\n", $1, was, now > "/dev/stderr"; bad++ }
    else if (now < was) fell++
  }
  END {
    for (p in allowed) if (!(p in seen) && allowed[p] > 0) fell++
    if (bad) {
      print "suppression-ratchet: new lint suppressions above. Fix the code instead of" > "/dev/stderr"
      print "silencing the check; agents copy suppressions into new code." > "/dev/stderr"
      exit 1
    }
    if (fell) printf "suppression-ratchet: %d file(s) improved; run --update to lock it in.\n", fell
    else print "suppression-ratchet: ok"
  }'
