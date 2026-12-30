#!/usr/bin/env bash
# Check the edges of the disputed line and every off-path strategy.
# Usage: bash replay.sh CLUSTER_BIN WHITE_TOOLS NEW_OUTPUT
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../../../../.." && pwd)
nx=$p/../../../strike/nxh3
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search")
for v in bits mail;do
    cfg=()
    if [[ $v == bits ]];then cfg=(-DBITBOARD);fi
    "${cc[@]}" "${cfg[@]}" "$p/siblings.cpp" -o "path-$v"
    "${cc[@]}" "$nx/kd8/$v.cpp" -o "$v"
done
d=$p/data
k=$(cat "$p/../key")
[[ ${#k} == 133 && ${k:77:16} == a7a3b1a3d8d2c1d2 ]]
zstd -qdc "$d/support.zst" >trees
gzip -dc "$p/../a3.gz" >others
zstd -qdc "$d/kd7.zst" >kd7
zstd -qdc "$d/black.zst" >defense
# In the sorted list of 12 moves, entry 3 (zero based) is ...Kd7.
[[ $(od -An -tu1 -N1 defense) -eq 3 ]]
mkdir dag rook
cp "$d/rook.dag" rook/1.dag
for n in {1..11};do zstd -qdc "$d/$n.dag.zst" >"dag/$n.dag";done

checktrees(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
# A finite sibling must be a win for the player to move, who is the
# defender of the corresponding side of the main line.
cover(){
    local side=$1 input=$2 rows=$3
    awk -v c="$side" '$1==c{print $2}' path |sort >required
    awk 'NR==FNR{need[$1]=1; next} $1 in need {print}' required "$input" >"$side"
    checktrees "$side"
    cut -f1 "$side.sign"|sort|cmp - required
    awk -v n="$rows" '$2!=1{exit 1}END{if(NR!=n)exit 1}' "$side.sign"
}
safety(){
    local key=$1 proof=$2 stats=$3
    shift 3
    local jobs=()
    for v in bits mail;do
        if "./$v" "$key" "$@" </dev/null 2>/dev/null;then exit 1;fi
        "./$v" "$key" "$@" <"$proof" >"$proof.$v.result" &
        jobs+=("$!")
    done
    for j in "${jobs[@]}";do wait "$j";done
    for v in bits mail;do cmp "$proof.$v.result" "$stats";done
}

for order in a7a3b1a3d8d2c1d2 d8d2c1d2a7a3b1a3;do
    # Rebind all histories, even though the board is the same after move 12.
    alt=${k:0:77}$order${k:93}
    start=${alt:0:97}
    rewrite(){ sed "s/^${k:0:93}/${alt:0:93}/" "$1"; }
    ./path-mail "$start" "$alt" >path
    ./path-bits "$start" "$alt"|cmp - path
    rewrite trees >source
    cover white source 29
    rewrite "$d/sign" |sort |cmp - <(sort white.sign)
    rewrite others >old
    cover black old 21

    ./path-mail "$alt" "${alt}e7d7" >last
    ./path-bits "$alt" "${alt}e7d7" |cmp - last
    awk '$1!="white"{exit 1} END{if(NR!=11)exit 1}' last
    rewrite "$d/dag.sign" >sign
    awk '$2!=1||NF!=6{exit 1} END{if(NR!=11)exit 1}' sign
    cut -f1,2 sign >manifest
    cut -f1 sign|sort|cmp - <(cut -f2 last|sort)
    for v in verify verifybits;do "$white/$v" dag <manifest |cmp - sign;done
    safety "${alt}e7d7" kd7 "$d/kd7.bits"
    printf '%se7d7d1d7\t1\n' "$alt" >rook/manifest
    printf '%se7d7d1d7\t1\t17\t17\t7\t6\n' "$alt" >rook/expected
    for v in verify-dag verify-dag-bits;do
        "$w/$v" rook <rook/manifest |cmp - rook/expected
    done
    safety "$alt" defense "$d/black.bits" black
    echo "$start DRAW (both sides can avoid defeat)"
done
