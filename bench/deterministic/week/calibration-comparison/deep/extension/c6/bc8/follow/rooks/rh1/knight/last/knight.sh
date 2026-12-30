#!/usr/bin/env bash
# Test one Black reply on four related positions.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: knight.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3f7f5c1g1h2g1b
zstd -dc "$here/knight.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/knight.tsv"
done
awk -v k="$root" 'BEGIN{split("c3b2 c3b3 c3b4 c3c2",m)} $1!=k m[NR] "h7g5"||$2!=(NR==3?1:-1){exit 1}END{if(NR!=4)exit 1}' "$here/knight.tsv"
echo 'After 29.a3, 31...Ng5 wins for Black against Kb2, Kb3 and Kc2. White wins after Kb4 Ng5.'
