#!/usr/bin/env bash
# Matched comparison on an immutable snapshot of one *completed* round.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
[[ $# == 5 && $4 =~ ^[1-9][0-9]*$ ]]
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
track=$(realpath "$3")
wave=$4
mkdir "$5";cd "$5"
mkdir history new
f=("$track"/round."$wave".*)
[[ ${#f[@]} == 1 && -s $f/gpu/COMPLETE ]]
mode=$(cut -f2 "$f/cpu/report")
policies=(counter128 bands128 material128 negamax128)
export SCOUT_POLICY=${policies[(wave-1)%4]}
for ((i=wave-4;i>0 && i>=wave-64;i-=4));do
    for dir in "$track"/round."$i".*;do
        [[ -s $dir/gpu/COMPLETE && $(cut -f2 "$dir/cpu/report") == "$mode" ]]||continue
        target=history/${dir##*/}
        mkdir "$target"
        ln -s "$dir/gpu" "$target/gpu"
        echo "offline $mode $SCOUT_POLICY 96000,640000,4100000" >"$target/dispatch"
    done
done
awk '{print FNR*(FILENAME==ARGV[1]?1:3),$1}' "$f/cpu/gaps" "$f/cpu/variants" |
    sort -k1,1n -k2,2 |awk '!seen[$2]++{print $2}' >all
head -300 all >old.keys
cmp old.keys "$f/keys"
bash "$p/select.sh" history "$wave" "$mode" offline new <all >new.keys
[[ $(wc -l <new.keys) == $(wc -l <old.keys) ]]
cat new/selection
# Reverse the test order for the second wave.
order=(old new)
if ((wave%4==2));then order=(new old);fi
for which in "${order[@]}";do
    "$w/check" --positions <"$which.keys" |
        awk -v s="$mode" '{print $0"\t"($3==substr(s,1,1)?1:-1)}' >"$which.tasks"
    "$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/$which.run" 96000,640000,4100000 <"$which.tasks"
    if [[ -s $which.run/proofs.tsv ]];then
        "$w/check" <"$which.run/proofs.tsv" >"$which.signs"
        "$w/bits" <"$which.run/proofs.tsv" |cmp - "$which.signs"
    else
        : >"$which.signs"
    fi
    awk -F '\t' -v q="$which" 'FILENAME==ARGV[1]{want[$1]=$3;next}
        {hit+=($2==want[$1]);n+=$3;verified++}END{print q,verified+0,hit+0,n+0}' "$which.tasks" "$which.signs"
done
touch COMPLETE
