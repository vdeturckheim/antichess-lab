#!/usr/bin/env bash
# Verify full opening histories independently. Each row below is a separate
# local test. A gap at a deeper root never counts as an answer at its parent.
set -euo pipefail
export LC_ALL=C
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
(cd "$p"; sha256sum --quiet --strict -c SHA256SUMS)

start=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7e8d7b1a3b4a2a1a2e7e6c4c5f8c5b2b3c5a3a2a3d8h4a3a7a8a7c1a3h4h2h1h2a7a3h2h7a3b3h7g7g8e7g7e7d7e7d2d3
r=${start}b3d3e2d3
moves(){ "$bin/check" --positions |"$bin/expand"|cut -f1; }
forced(){
    printf '%s\n' "$1" |moves >children
    printf '%s\n' "$1$2" |cmp - children
}
forced "$start" b3d3
forced "${start}b3d3" e2d3
forced "${r}c8a6f2f4" a6d3
forced "${r}c8a6f2f4a6d3" f1d3
zstd -qdc "$p/../rooks.zst" "$p/../extra.zst" |
    awk -v k="$r" 'index($1,k)==1 && length($1)==length(k)+4' >old
zstd -qdc "$p/white.zst" >new
[[ $(wc -l <old) == 9 && $(wc -l <new) == 49 ]]
cat old new >trees
"$bin/check" <trees >signs
"$bin/bits" <trees |cmp - signs
awk 'NF!=3||seen[$1]++||$2!=1||$3<1{exit 1}
     NR>9{n+=$3}END{if(NR!=58||n!=1610593)exit 1}' signs
sort -cu "$p/open.keys"
cut -f1 signs |sort >solved
touch legal
count(){
    k=$1
    echo "$k" |moves |sort >children
    cat children >>legal
    comm -12 solved children >wins
    [[ $(wc -l <children) == "$3" && $(wc -l <wins) == "$2" ]]
    echo "$4  $2/$3 verified for White"
}
count "$r"                         9 24 '18.exd3'
count "${r}c8a6f2f4a6d3f1d3"     20 24 '18...Ba6 19.f4 Bxd3 20.Bxd3'
count "${r}h8e8g2g4"             14 16 '18...Re8 19.g4'
count "${r}h8h3g1h3"              5 13 '18...Rh3 19.Nxh3'
count "${r}h8h3g1h3c7c6f1e2"    10 12 '18...Rh3 19.Nxh3 c6 20.Be2'
cat solved "$p/open.keys" |sort >listed
sort legal |cmp - listed
echo '17.d3 remains unresolved.'
