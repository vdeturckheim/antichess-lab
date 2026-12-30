#!/usr/bin/env bash
# Repeat a successful search from its named leaf.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: search.sh WEEK_TOOLS PILOT LEAF_NAME NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?set WDL to an absolute table search path}"
w=$(realpath "$1")
bin=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
parent=$(cat "$d/../nh6/key")
row=$(awk -v f="$3" '$1==f{print}' "$d/budgets.tsv")
read -r name slots scale <<<"$row"
[[ $name == "$3" && -n $slots && -n $scale ]]
IFS=. read -r path side prof pieces <<<"$name"
k=$parent$path
[[ $(cut -f1 "$d/leaves/$name/verify") == "$k" && $side == black ]]
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
export PILOT_SIDE=black PILOT_SIGN=1 WDL_PIECES=$pieces PILOT_PRUNE=$pieces
if (((${#k}-69)%8));then export PILOT_SIGN=-1;fi
mkdir "$4"
cd "$4"
printf '%s\t1\n' "$k" >manifest
/usr/bin/time -f '%e %U %M %x' -o plan.time "$bin/pilot" "$k" "$pieces" "$slots" "$prof" "$scale" >plan 2>plan.log
/usr/bin/time -f '%e %U %M %x' -o find.time "$bin/finish-small" "$k" plan 135000000 built >stats 2>finish.log
"$w/verify-dag" built <manifest >sign
"$w/verify-dag-bits" built <manifest |cmp - sign
awk -v k="$k" -v s="$PILOT_SIGN" '$1!=k||$2!=s||NF!=6{exit 1} END{if(NR!=1)exit 1}' sign
cat sign
