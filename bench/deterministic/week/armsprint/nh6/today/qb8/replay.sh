#!/usr/bin/env bash
# Enumerate all moves at each advertised split, then subtract checked wins.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN BLACK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
if [[ ${A5:-0} == 1 ]];then d="$d/a5";fi
w=$(realpath "$1")
white=$(realpath "$2")
black=$(realpath "$3")
mkdir -- "$4"
cd "$4"
g++ -std=c++23 -O3 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
base=$(cat "$week/armsprint/nh6/today/qb8/base")
for side in black white;do
    mkdir "$side"
    i=0
    for file in "$d/$side/"*.zst;do
        name=${file##*/}
        k=$base${name%.zst}
        ((++i))
        zstd -dcq "$file"|./ranks decode "$side" "$k" >"$side/$i.dag" 2>>sizes
        printf '%s\t1\n' "$k" >>"$side.keys"
    done
    "${!side}/verify" "$side" <"$side.keys" >"$side.sign" &
    job=$!
    "${!side}/verifybits" "$side" <"$side.keys" >"$side.bits"
    wait "$job"
    cmp "$side.sign" "$side.bits"
    awk 'NF!=6||$2!=1||used[$1]++{exit 1}' "$side.sign"
    cut -f1 "$side.keys"|cmp - <(cut -f1 "$side.sign")
    sort "$side.sign" >"$side.sorted"
    if [[ $side == white && ${A5:-0} != 1 ]];then
        sort "$d/white.tsv" "$d/d5.sign" |cmp - white.sorted
    else
        cmp "$d/$side.tsv" "$side.sorted"
    fi
done
check(){
    local k=$1 side=$2 n=$3
    shift 3
    echo "$k"|"$w/check" --positions|"$w/expand" |cut -f1|sort -u >legal
    [[ $(wc -l <legal) == "$n" ]]
    awk -v k="$k" 'index($1,k)==1 && length($1)==length(k)+4{print $1}' "$side.sorted" >used
    comm -13 legal used|cmp - /dev/null
    printf '%s\n' "$@" |sed "s/^/$k/"|sort >expected
    comm -23 legal used|cmp - expected
    cat used >>accounted
    echo "$side wins $(wc -l <used)/$n"
}
if [[ ${A5:-0} == 1 ]];then
    a=${base}f7c7c6c7b1d2g7g5h2h6f8h6f2e3h6f8a4a5
    check "$a" white 17 d6d5
    check "${a}d6d5" black 18 c1a3 d2c4 e3f4
    check "${a}d6d5c1a3f8a3" black 16 a5a6 d2c4 d2e4 e3f2 e3f3 e3f4
    check "${a}d6d5c1a3f8a3e3f3" white 25 a3d6 a3e7 a3f8 a8c8 g5g4
else
check "$base" black 5 f7c7
check "${base}f7c7" white 3 c6c7
check "${base}f7c7c6c7" black 2 b1d2
check "${base}f7c7c6c7b1d2" white 17 g7g5
check "${base}f7c7c6c7b1d2g7g5" black 27 h2h4 h2h6
fi
sort accounted |cmp - <(cut -f1 black.sorted white.sorted|sort)
