#!/usr/bin/env bash
# Reproduce the follow-up counts with both independent CPU checkers.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
d=$p/later
bash "$p/merge.sh" "$1" "$2" "$d"/{directA,e5,g5,whiteK.tsv,retry,moves,kd8front,deeperKd}.gz
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5
awk -v p="$q" '
    $1==p"c6e8d5a2a1a2" && $3==20 && $5==19{a++}
    $1==p"c6e8d5d2e1d2" && $3==20 && $5==13{b++}
    $1==p"c6c7d5a2a1a2a8b8c7a7b8b2a2b2c8h3g2h3" && $3==11 && $5==9{c++}
    END{if(a!=1||b!=1||c!=1)exit 1}' "$2/coverage"
awk 'FILENAME==ARGV[1]{s[$1];next}
    $2!=0||$1 in s{exit 1}END{if(FNR!=3)exit 1}' "$2/all.sign" "$d/holes"
awk '{n+=$3}END{print NR,"checked histories,",n,"tree nodes"}' "$2/all.sign"
