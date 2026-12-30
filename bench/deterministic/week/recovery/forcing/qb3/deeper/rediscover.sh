#!/usr/bin/env bash
# Repeat only the two Black searches that supplied published branches.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
(($#==2)) || { echo "usage: rediscover.sh BIN NEW_DIR" >&2; exit 2; }
bin=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
bash "$p/../../../../alternatives/d5/build.sh" "$bin/jobs" shared
root=$(sed -n '2p' "$p/../leaders")
pivot=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5
unset D5_NO_SHARE
shared/split "$root" black 53500000 13 10 10 first.open >first.tsv 2>first.log
shared/split "$pivot" black 51700000 13 10 10 pivot.open >pivot.tsv 2>pivot.log
# Cut at two Black decisions, discarding any partial strategies beneath them.
awk 'FNR==NR{open[$1];next}
    {for(k in open)if(index($1,k)==1) next;print}' \
    "$p/open.keys" pivot.tsv >siblings.tsv
cat first.tsv siblings.tsv |sort >trees
"$bin/check" <trees >signs
"$bin/bits" <trees |cmp - signs
gzip -dc "$p/trees.tsv.gz" |cmp - trees
echo "Both searches reproduced all 12 new certificates byte for byte."
