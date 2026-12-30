#!/usr/bin/env bash
# Supply the existing tools and a fresh work directory.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: test.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
g++ -std=c++23 -O3 -march=native -I"$week/../../.." "$d/stitch.cpp" -o stitch
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN
mkdir inputs new
root=$(head -1 "$d/../six/remaining")d7c6
prefix=${root:0:53}
i=0
for f in "$d"/../a6/black/*.zst;do
    suffix=${f##*/}
    ((++i))
    key=$prefix${suffix%.zst}
    printf '%s\t1\n' "$key" >>manifest
    zstd -dqc "$f" >inputs/$i.dag
done
[[ $i == 18 ]]
code=0
./stitch black "$root" manifest inputs >partial 2>gaps ||code=$?
[[ $code == 2 ]]
awk '$1=="missing"{print $2}' gaps|sort >missing
printf '%s\n' "${root}a3b5" "${root}b3b4" "${root}e1d1"|cmp - missing
# One child, presented twice, must be read twice yet emitted only once.
k=$(head -1 manifest|cut -f1)
head -1 manifest >single
cat single single >repeat
mkdir twin
cp inputs/1.dag twin/1.dag
cp inputs/1.dag twin/2.dag
./stitch black "$k" repeat twin >new/1.dag
cmp inputs/1.dag new/1.dag
"$w/verify-dag" new <single >signed
"$w/verify-dag-bits" new <single |cmp - signed
[[ $(cut -f1 signed) == "$k" && $(cut -f2 signed) == 1 ]]
reject(){
    local rc=0
    ./stitch black "$k" repeat twin >/dev/null 2>reason ||rc=$?
    [[ $rc == 1 ]]
}
: >twin/2.dag
reject
echo a1a1 >twin/2.dag
reject
cat inputs/1.dag inputs/1.dag >twin/2.dag
reject
# Replay a White stream and compare both checkers.
f=$d/../a6/white/d6d5.zst
zstd -dqc "$f" >twin/1.dag
k=${prefix}d6d5
printf '%s\t1\n' "$k" >single
./stitch white "$k" single twin >new/1.dag
cmp twin/1.dag new/1.dag
"$v/verify" new <single >signed
"$v/verifybits" new <single |cmp - signed
[[ $(cut -f1 signed) == "$k" && $(cut -f2 signed) == 1 ]]
echo 'PASS both winners, missing siblings, repeated input, malformed streams'
