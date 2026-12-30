#!/usr/bin/env bash
# Regenerate one CPU search. Exit on an incomplete or divergent strategy.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: search.sh PILOT DIRECTORY_NAME NEW_OUTPUT' >&2;exit 2; }
: "${WDL:?set WDL to an absolute table search path}"
bin=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
parent=$(head -1 "$d/../residual"|cut -f1)
row=$(awk -v f="$2" '$1==f{print}' "$d/budgets.tsv")
read -r name slots scale <<<"$row"
[[ $name == "$2" && -n $slots && -n $scale ]]
IFS=. read -r path side prof pieces <<<"$name"
k=$parent$path
[[ $(cut -f1 "$d/$name/verify") == "$k" ]]
unset PILOT_RESUME_MOVES
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
export PILOT_SIDE=$side PILOT_SIGN=1 WDL_PIECES=$pieces PILOT_PRUNE=$pieces
if [[ $side == white ]];then
    if ((${#k}%8==5));then export PILOT_SIGN=-1;fi
elif [[ $side == black ]];then
    if ((${#k}%8==1));then export PILOT_SIGN=-1;fi
else exit 2;fi
mkdir "$3"; cd "$3"
printf '%s\t1\n' "$k" >manifest
/usr/bin/time -f '%e %U %M %x' -o plan.time "$bin/pilot" "$k" "$pieces" "$slots" "$prof" "$scale" >plan 2>plan.log
if ! /usr/bin/time -f '%e %U %M %x' -o first.time "$bin/finish-small" "$k" plan 135000000 first >stats 2>finish.log;then
    test -s first/unfinished
    export PILOT_RESUME_MOVES=$PWD/first/unfinished PILOT_RESET_DEPTH=28
    /usr/bin/time -f '%e %U %M %x' -o retry.time "$bin/finish-small" "$k" plan 130000000 built >retry.stats 2>retry.log
else mv first built;fi
for v in verify verifybits;do
    /usr/bin/time -f '%e %U %M %x' -o "$v.time" "$bin/$side/$v" built <manifest >"$v"
done
cmp verify verifybits
cmp verify "$d/$name/verify"
zstd -qdc "$d/$name/win.zst" |cmp - built/1.dag
cat verify
