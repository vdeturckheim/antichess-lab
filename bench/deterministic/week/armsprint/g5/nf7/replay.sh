#!/usr/bin/env bash
# Check the full history at every leaf. Non-loss in the other capture
# is independent, and never supplies a signed value to this replay.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"; cd "$3"
k=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2g7g5h2h4g5h4f1h3c8h3g1h3d8b8h3g5b8b2g5f7
q=${k}b2c1f7d6
g=${k}e8f7c1b2
expand() { printf '%s\n' "$@" | "$w/check" --positions | "$w/expand" | cut -f1 |sort; }
expand "${k%????}" |cmp - <(printf '%s\n' "${k%????}c1b2" "$k")
for t in "$q" "$g";do expand "${t%????}" |cmp - <(echo "$t");done

zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >trees.tsv
"$w/bits" <trees |cmp - trees.tsv
cmp trees.tsv "$d/trees.tsv"
awk 'NF!=3||$2!=1||$3<1||seen[$1]++{exit 1}' trees.tsv

mkdir dag
for t in b2a1 b2c1f7d6c1b1 b2c1f7d6c1d2;do
    zstd -qdc "$d/$t.zst" >dag/1.dag
    printf '%s\t1\n' "$k$t" >key
    "$white/verify" dag <key >signed
    "$white/verifybits" dag <key |cmp - signed
    awk -v k="$k$t" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' signed
    cat signed >>wins
done
cmp wins "$d/wins"
cut -f1 trees.tsv wins |sort >covered
# Check the exact denominator, including every unscored move. The
# expected signs above are relative to the player to move in each row.
: >legal
counts=(3/5 3/5 14/17 10/16 8/18)
i=0
for t in "$k" "$q" "${q}c7d6" "${q}e7d6" "$g";do
    expand "$t" >children
    cat children >>legal
    count=$(comm -12 children covered |wc -l)/$(wc -l <children)
    [[ $count == "${counts[i]}" ]]
    printf '%s\t%s\n' "$t" "$count"
    i=$((i+1))
done
cat covered "$d/gaps" |sort |cmp - <(sort legal)
touch VERIFIED
