#!/usr/bin/env bash
# Only publish rows on full agreement, including counts, sign and height.
set -euo pipefail
[[ $# == 3 && ($2 == white || $2 == black) ]] || {
    echo 'usage: bash check.sh BIN_DIR white|black MOVES.dag < keys' >&2
    exit 2
}
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cat >"$t/keys"
for kind in array bits;do
    "$1/$2-$kind" "$3" <"$t/keys" >"$t/$kind"
done
cmp -s "$t/array" "$t/bits" || { echo 'checker mismatch' >&2;exit 1; }
cat "$t/array"
