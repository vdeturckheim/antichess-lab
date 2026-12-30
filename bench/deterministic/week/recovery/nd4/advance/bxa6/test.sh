#!/usr/bin/env bash
# Use a successfully verified replay directory as input.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: test.sh WEEK_BIN REPLAY_DIR' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
src=$2
audit(){ bash "$d/audit.sh" "$1" "$src/signed" "$2"; }
audit "$1" "$src/open"
sed '2d' "$src/open" >"$t/missing"
{ cat "$src/open";head -1 "$src/signed"|cut -f1; } >"$t/overlap"
for f in missing overlap; do
    if audit "$1" "$t/$f";then echo "accepted $f" >&2; exit 1;fi
done
echo 'Rejected missing reply and duplicate leaf.'
