#!/usr/bin/env bash
# Paired wall time to the independently verified result. Each run gets
# both checkers, one process at a time. Counterbalance the ordering.
set -euo pipefail
export LC_ALL=C
[[ $# == 6 && $1 =~ ^(ABBA|BAAB)$ ]] || {
    echo 'usage: compare.sh ABBA|BAAB ARRAY STOCK_BITS FORWARD_BITS STREAM_DIRECTORY NEW_DIRECTORY' >&2;exit 2;
}
order=$1
array=$(realpath "$2")
stock=$(realpath "$3")
forward=$(realpath "$4")
src=$(realpath "$5")
mkdir "$6";cd "$6"
ulimit -c 0
ulimit -v 8050000
sha256sum "$src/1.dag" |awk '{print $1}' >sha256
test "$(wc -l <"$src/manifest")" == 1
printf 'trial\torder\tstage\tseconds\tpeak_kib\texit\n' >times.tsv
for step in 0 1 2 3;do
    letter=${order:step:1}
    bits=$stock
    if [[ $letter == B ]];then bits=$forward;fi
    begin=$EPOCHREALTIME
    for name in array bits;do
        /usr/bin/time -f '%e\t%M\t%x' -o "$step.$name.time" "${!name}" "$src" <"$src/manifest" >"$step.$name"
        cmp 0.array "$step.$name"
        printf '%s\t%s\t%s\t%s\n' "$step" "$letter" "$name" "$(cat "$step.$name.time")" >>times.tsv
    done
    awk -v step="$step" -v l="$letter" -v a="$begin" -v b="$EPOCHREALTIME" '
        {if($2>peak)peak=$2}
        END{printf "%d\t%s\tpaired\t%.6f\t%d\t0\n",step,l,b-a,peak}
    ' "$step.array.time" "$step.bits.time" >>times.tsv
done
awk 'NF!=6 || $2!=1 {exit 1}END{if(NR!=1)exit 1}' 0.array
cp 0.array sign
touch VERIFIED
cat times.tsv
