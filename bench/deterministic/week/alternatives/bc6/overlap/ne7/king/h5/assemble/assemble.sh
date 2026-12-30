#!/usr/bin/env bash
# Without KG6_DIR a successful audit produces one gap and no certificate.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]] || { echo 'usage: assemble.sh WEEK_BIN NEW_DIR [KG6_DIR]' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
d=$(realpath "$here/..")
week=$(realpath "${WEEK_SOURCE:-$d/../../../../../..}")
repo=$(realpath "$week/../../..")
pilot=$week/recovery/strike/ten-g3/pilot
w=$(realpath "$1")
kg=
if [[ $# == 3 ]];then kg=$(realpath "$3");fi
mkdir "$2"
out=$(realpath "$2")
white=${WHITE_DAG_BIN:-$w/white}
if [[ -n $kg ]];then
    if [[ ! -x $white/verifybits ]];then
        white=$out/white
        bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
    fi
    white=$(realpath "$white")
    bits=$(realpath "${WHITE_FORWARD_BIN:-$white/verifybits}")
fi
cd "$out"
origin=$(awk '$1~/f8b4c2b4h8b8$/{print $1}' "$d/../open.tsv")
r=$(cat "$d/root")
[[ -n $origin && $r == "${origin}a7b8kh7h5" ]]
p=${r}g3g4h5g4h2h3g4h3
at=${p}h1h3
kg6=${at}f7g6
kids(){ echo "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort; }
[[ $(kids "${r}g3g4") == "${r}g3g4h5g4" && $(kids "${p%????}") == "$p" ]]
kids "$p" |cmp - <(printf '%s\n' "${p}g1h3" "$at")
kids "$at" >legal
[[ $(wc -l <legal) == 10 ]]
sed '/^struct Codec /,$d' "$pilot/ranks.cpp" >rank-keys.inc
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$PWD" -I"$repo" -I"$pilot" "$here/join.cpp" -o join
add(){
    local type=$1 path=$2 sign=$3
    printf '%s\t%s\t%s\n' "$type" "$path" "$sign" >>sources
}
for i in 2 3 4 5; do
    zstd -qdc "$d/$i.dag.zst" >"$i.dag"
    add dag "$i.dag" "$(sed -n "${i}p" "$d/sign.tsv")"
done
for arm in kf6/reunion kf8 kg8 kg7 g4;do
    file=${arm%/*}.rank
    if [[ $arm == kf8 || $arm == kg8 ]];then
        zstd -qdc --patch-from=kf6.rank "$d/$arm/choices.patch.zst" >"$file"
    else
        zstd -qdc "$d/$arm/choices.zst" >"$file"
    fi
    add rank "$file" "$(head -1 "$d/$arm/sign.tsv")"
done
cut -f3 sources |sort >nine
comm -23 legal nine >open
cmp open <(echo "$kg6")
[[ $(wc -l <nine) == 9 ]]
cat nine open |sort |cmp - legal
if [[ -n $kg ]];then
    [[ -f $kg/1.dag && -s $kg/sign ]]
    awk -v k="$kg6" '$1!=k||$2!=1||NF!=6{exit 1} END{if(NR!=1)exit 1}' "$kg/sign"
    ln -s "$kg/1.dag" kg6.dag
    add dag kg6.dag "$(cat "$kg/sign")"
    cut -f3 sources |sort |cmp - legal
    printf '%s\t1\n' "$kg6" >kg6.manifest
    for v in verify verifybits;do
        exe=$white/$v
        if [[ $v == verifybits ]];then exe=$bits;fi
        "$exe" "$kg" <kg6.manifest >"kg6.$v"
        cmp "$kg/sign" "kg6.$v"
    done
    gap=-
else
    gap=$kg6
fi
rc=0
./join "$at" "$gap" sources >candidate 2>report ||rc=$?
cat report >&2
if [[ -z $kg ]];then
    [[ $rc == 2 && $(grep -c '^?$' candidate) == 1 ]]
    awk '$1=="missing"{print $2}' report >gaps
    cmp gaps open
    mv candidate partial.moves
    printf 'Only 28...Kg6 remains. This is a partial stream.\n'
else
    [[ $rc == 0 ]]
    mkdir checking
    mv candidate checking/1.dag
    printf '%s\t1\n' "$r" >checking/manifest
    for v in verify verifybits;do
        exe=$white/$v
        if [[ $v == verifybits ]];then exe=$bits;fi
        "$exe" checking <checking/manifest >"checking/$v.tsv"
    done
    cmp checking/verify.tsv checking/verifybits.tsv
    awk -v k="$r" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' checking/verify.tsv
    cp checking/verify.tsv checking/sign
    mv checking joined
    mv open missing-in-nine
    cat joined/sign
fi
