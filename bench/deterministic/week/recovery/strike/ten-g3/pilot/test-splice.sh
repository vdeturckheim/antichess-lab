#!/usr/bin/env bash
# Tables and the search process are not needed for these offline controls.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: test-splice.sh PILOT_BUILD NEW_DIR' >&2; exit 2; }
bin=$(realpath "$1")
p=$(cd "$(dirname "$0")" && pwd)
unset WDL PILOT_MERGE PILOT_GRAFT
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
mkdir "$2";cd "$2"
key=$(head -1 "$p/../ne7/g6.keys")
zstd -qdc "$p/example.zst" >original
printf '%s\t1\n' "$key" >manifest
risk(){ "$bin/risk" "$key" "$p/example.plan" "$@"; }
risk original 99 100 >safe
[[ ! -s safe ]]
risk original 69 100 >tight
awk -v k="$key" 'NR==1 && $1!=k{exit 1} $4>q{q=$4}END{if(NR!=15 || q!=71)exit 1}' tight
printf '?\n' >hole
head -n -1 original >short
cat original hole >long
printf 'e2e2\n' >illegal
for old in original hole;do
    "$bin/splice" "$key" "$old" "$key" original "fixed-$old" >"$old.tsv"
    cmp original "fixed-$old/1.dag"
    for v in verify verifybits;do
        "$bin/white/$v" "fixed-$old" <manifest >"$old.$v"
    done
    cmp "$old.verify" "$old.verifybits"
    awk -v k="$key" '$1!=k || $2!=1 || $4!=72463 || NF!=6 {exit 1}END{if(NR!=1)exit 1}' "$old.verify"
done
reject(){
    local status=0
    "$@" >rejected 2>diagnostic || status=$?
    [[ $status == 1 && ! -e rejected-dir/1.dag ]]
}
reject risk original 69 1
reject risk original 100 100
reject risk short 99 100
reject risk long 99 100
for f in hole illegal short long;do
    reject "$bin/splice" "$key" original "$key" "$f" rejected-dir
done
# A legal prefix from a second game cannot be spliced into this proof.
reject "$bin/splice" "$key" original xc2c4 original rejected-dir
reject "$bin/splice" "$key" short "$key" original rejected-dir
reject "$bin/splice" "$key" original "$key" original fixed-hole
cmp original fixed-hole/1.dag
week=$(cd "$p/../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$p/ranks.cpp" -o ranks
./ranks encode white "$key" <original >packed 2>counts
./ranks decode white "$key" <packed >again 2>decoded
cmp counts decoded
cmp original again
awk '$1!=72463 || $2!=44541 || $3<1 {exit 1}END{if(NR!=1)exit 1}' counts
head -c -1 packed >clipped
cat packed packed >doubled
reject ./ranks decode white "$key" <clipped
reject ./ranks decode white "$key" <doubled
reject ./ranks encode white "$key" <short
reject ./ranks encode white "$key" <long
# Hand a missing first Black decision to the repair tool.
"${CXX:-g++}" -std=c++23 -O3 -DJOIN_TEMPLATE -I"$repo" "$week/bridge/join.cpp" -o template
./template xc2c4 /dev/null /dev/null pending >gaps
cmp hole pending/unfinished
[[ ! -e pending/1.dag ]]
awk '$1!="xc2c4" || $2!="missing" {exit 1}END{if(NR!=1)exit 1}' gaps
echo 'Splice controls passed'
