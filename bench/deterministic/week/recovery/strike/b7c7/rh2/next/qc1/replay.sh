#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
(($#==2)) || exit 2
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
root=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5h1h7h8h7c8e8h7h2e8f8h2f2f8e7
printf '%s\n' "${root}f2f1e7c7f1c1c7c1g8h6b1c3h6g8c3d5g8f6d5f6g5g4f6g4f7f6g4f6a7a5" "${root}g8e7g1h3f2f1" |cmp - "$p/open"
awk -v r="$root" '{k=$1;while(k!=r){a=substr(k,1,length(k)-4);print a,k;k=a}}' "$p/open" |sort -u >edges
cut -d' ' -f1 edges|sort -u |"$w/check" --positions |"$w/expand" >moves
awk 'FILENAME=="edges"{path[$2]=1;next}
    $1 in path {delete path[$1];next}
    $3=="w"{print $1}
    END{if(length(path))exit 1}' edges moves |sort >required
zstd -qdc "$p/cut.zst" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1{exit 1}{n+=$3;print $1} END{if(n!=608651||NR!=30)exit 1}' signs |sort |cmp - required
echo "30 White wins verified. Two unresolved histories remain."
