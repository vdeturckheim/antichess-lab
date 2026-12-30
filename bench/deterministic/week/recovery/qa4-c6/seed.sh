#!/usr/bin/env bash
# One copy per rank, using the checked 5...Bxg4 continuations.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 3 && $3 =~ ^[23]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/replay.sh" "$w"
zstd -qdc "$d/proofs.zst" >seeds
"$w/check" <seeds >sign
"$w/bits" <seeds |cmp - sign
"$w/book" checked.db add <seeds
"$w/book" checked.db check
awk -v r="$3" '(NR-1)%2==r-2{print substr($1,10)}' "$d/bishopfirst.open" >tracks
sed 's/^/xc2c4b8c6/' tracks |"$w/check" --positions >positions
test "$(wc -l <positions)" == 3
touch PREPARED
