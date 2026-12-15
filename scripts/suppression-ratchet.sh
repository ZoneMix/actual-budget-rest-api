#!/usr/bin/env bash
# suppression-ratchet: lint suppressions may go down, never up.
#
# Agents copy what they read, suppressions included, so one `eslint-disable` spreads.
# This counts suppression markers per tracked file and compares them with a committed
# baseline. A file may drop below its baseline; no file may rise above it, and a file
# missing from the baseline may hold none.
#
#   scripts/suppression-ratchet.sh            check (pre-push and CI run this)
#   scripts/suppression-ratchet.sh --update   lock in a decrease (refuses any increase)
#   scripts/suppression-ratchet.sh --update --allow-increase
#                                             accept an increase: only with a reviewer's yes
#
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

mode="${1:-check}"
allow_increase=0
[ "${2:-}" = "--allow-increase" ] && allow_increase=1
case "$mode" in check | --update) ;; *) echo "usage: $0 [--update [--allow-increase]]" >&2; exit 2 ;; esac

write_baseline() {
  {
    echo "# suppression-ratchet baseline: path<TAB>count. Lower numbers are progress."
    [ -n "$current" ] && printf '%s\n' "$current"
  } > "$BASELINE"
  total="$(printf '%s\n' "$current" | awk -F'\t' 'NF == 2 { s += $2 } END { print s + 0 }')"
  echo "suppression-ratchet: baseline written ($total suppressions). Commit $BASELINE."
}

if [ ! -f "$BASELINE" ]; then
  if [ "$mode" = "--update" ]; then write_baseline; exit 0; fi
  echo "suppression-ratchet: no $BASELINE. Run '$0 --update' once and commit it." >&2
  exit 1
fi

# compare: prints rises to stderr; exits 1 if any file rose, 0 otherwise.
compare() {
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
    if (bad) exit 1
    if (fell) printf "suppression-ratchet: %d file(s) improved; run --update to lock it in.\n", fell
    else print "suppression-ratchet: ok"
  }'
}

if compare; then
  [ "$mode" = "--update" ] && write_baseline
  exit 0
fi
if [ "$mode" = "--update" ] && [ "$allow_increase" = 1 ]; then
  echo "suppression-ratchet: accepting the increase above (--allow-increase)." >&2
  write_baseline
  exit 0
fi
echo "suppression-ratchet: new lint suppressions above. Fix the code instead of" >&2
echo "silencing the check; agents copy suppressions into new code." >&2
[ "$mode" = "--update" ] && echo "Refusing to raise the baseline without --allow-increase." >&2
exit 1
