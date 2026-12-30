#!/usr/bin/env bash
# Validate scope against actual replayed wins, independent of pilot numbers.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?week binaries}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
bash "$d/../tally.sh" "$w" "$t/wins"
cd "$t"
echo '15 0 7 683351'|cmp - wins/counts
for rank in 0 1 2 3;do
    awk -v r="$rank" 'NF!=12 || $1!=r || seen[$2]++{exit 1}
        END{if(NR!=2)exit 1}' "$d/$rank.tsv"
    cat "$d/$rank.tsv" >>all
done
awk '$2=="xc2c4b8c6a2a3"{if($3!=3)exit 1;ctrl++;next}
    $3!=2 || $7!=29500000{exit 1}
    {print $2} END{if(ctrl!=1)exit 1}' all |sort |cmp - wins/missing
grep -q '^no safe candidate, prefix only$' "$d/control.log"
awk '$3==2{n++;s+=$6;elapsed+=$11}
     END{printf "%d unresolved replies, %.0f expansions, %.2f summed seed seconds\n",n,s,elapsed}' all
