#!/usr/bin/env bash
# Enumerate all moves at each advertised split, then subtract checked wins.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN BLACK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
w=$(realpath "$1")
white=$(realpath "$2")
black=$(realpath "$3")
mkdir -- "$4"
cd "$4"
g++ -std=c++23 -O3 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
base=$(cat "$d/base")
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
    if [[ $side == white ]];then
        sort "$d/white.tsv" "$d/d5.sign" |cmp - white.sorted
    else
        cmp "$d/black.tsv" black.sorted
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
check "$base" black 5 f7c7
check "${base}f7c7" white 3 c6c7
check "${base}f7c7c6c7" black 2 b1d2
check "${base}f7c7c6c7b1d2" white 17 g7g5
check "${base}f7c7c6c7b1d2g7g5" black 27 h2h4 h2h6
sort accounted |cmp - <(cut -f1 black.sorted white.sorted|sort)
