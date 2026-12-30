#!/usr/bin/env bash
# Each pair runs concurrently. Alternate submission order to reduce bias.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]] || { echo 'usage: trial.sh FINISH_SMALL WHITE_BIN RANKS PLAN.zst NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
branch=$(realpath "$d/../..")
engine=$(realpath "$1")
v=$(realpath "$2")
ranks=$(realpath "$3")
plan=$(realpath "$4")
mkdir -- "$5"
cd "$5"
unset PILOT_DONOR_KEY PILOT_DONOR_MOVES PILOT_GRAFT PILOT_REPLAN PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
export PILOT_DEFER_MISSING=1 PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PATH_LIMIT=511
export PILOT_RESET_DEPTH=20 WDL_PIECES=6
k=$(head -1 "$branch/residual" |cut -c1-109)e8d7c6d7a7a6d7c8n
other=$(cat "$branch/rh6/base")a8c8b1a3e8d7c6d7a7a6
zstd -dcq "$plan" >plan
printf '%s\t1\n' "$k" >manifest
printf '%s\t1\n' "$other" >source
mkdir donor
measure(){ /usr/bin/time -f '%e %U %M %x' -o "$1.time" nice -n14 "${@:2}"; }
measure decode "$ranks" decode white "$other" < <(zstd -dcq "$branch/rh6/knight/b1a3.zst") >donor/1.dag 2>decode.log
[[ $(head -1 donor/1.dag) == d7c8n ]]
measure check "$v/verify" donor <source >donor.sign
measure checkbits "$v/verifybits" donor <source |cmp - donor.sign
tail -n +2 donor/1.dag >input
run(){
    local name=$1
    if [[ $name == warm* ]];then
        export PILOT_DONOR_KEY=${other}d7c8n PILOT_DONOR_MOVES=$PWD/input
    fi
    measure "$name" "$engine" "$k" plan 52500000 "$name" >"$name.stats" 2>"$name.log"
    measure "$name.array" "$v/verify" "$name" <manifest >"$name.sign"
    measure "$name.bits" "$v/verifybits" "$name" <manifest |cmp - "$name.sign"
    awk -v k="$k" 'NF!=6 || $1!=k || $2!=-1{exit 1}END{if(NR!=1)exit 1}' "$name.sign"
    echo "$name verified"
}
run warm1 & a=$!
run base1 & b=$!
wait "$a"
wait "$b"
run base2 & b=$!
run warm2 & a=$!
wait "$b"
wait "$a"
for mode in base warm;do
    cmp "${mode}1/1.dag" "${mode}2/1.dag"
done
for j in warm1 base1 base2 warm2;do
    paste <(echo "$j") "$j.stats" "$j.time" "$j.array.time" "$j.bits.time"
done |tr ' ' '\t' >results.tsv
cat results.tsv
