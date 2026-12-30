#!/usr/bin/env bash
# Search the primary choice and the four rook sacrifices on four ranks.
set -euo pipefail
export LC_ALL=C SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
[[ $# == 4 && $3 =~ ^[0-3]$ ]] || { echo 'usage: search.sh WEEK_BIN OWNER RANK NEW_DIR' >&2;exit 2; }
w=$(realpath "$1");owner=$(realpath "$2");i=$3
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$4";cd "$4"
k=$(cut -f1 "$d/../kc7/eighth.tsv")
root=${k%e3e4g5g4g1e2g4h3b8c7g6g7}
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort |awk -v r="$i" '(NR-1)%4==r' >moves29
echo "${root}h3h$((i+4))" |"$w/check" --positions |"$w/expand" |cut -f1 >forced
test "$(wc -l <forced)" == 1
"$w/check" --positions <forced |"$w/expand" |cut -f1 |sort >moves30
for turn in 29 30;do
    cap=5150000
    if ((turn==30));then cap=7400000;fi
    "$w/check" --positions <"moves$turn" |awk '{print $0"\t1"}' >input
    /usr/bin/time -o "$turn.time" -f '%e %M %x' "$w/scout" "$owner" "$w/check" "$w/bits" "$turn" "$cap" <input >"$turn.log"
    zstd -qdc "$d/rank$i/$turn.zst" |cmp - "$turn/proofs.tsv"
done
touch VERIFIED
