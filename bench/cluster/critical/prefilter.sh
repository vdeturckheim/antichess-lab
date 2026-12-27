#!/usr/bin/env bash
# Single writer. Snapshot is immutable and chosen once per batch.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/all"
snap=$(readlink -f archive)
if ! ./probe "$snap" "$PROOFS" "$tmp/hits" <"$tmp/all" >"$tmp/misses";then
  ./gpu "$@" <"$tmp/all"
  exit
fi
if [[ -s $tmp/misses ]]; then
  SCORES="$tmp/gpu" ./gpu "$@" <"$tmp/misses"
else
  : >"$tmp/gpu"
  echo "$1,0,0,archive,0,0,0,0,,0"
fi
awk 'FILENAME!=ARGV[3]{s[$1]=$0;next} !($1 in s){exit 1} {print s[$1]}' \
  "$tmp/hits" "$tmp/gpu" "$tmp/all" >"$SCORES"
echo "$(date +%s) $(wc -l <"$tmp/hits") $(wc -l <"$tmp/all")" >>reuse.log
