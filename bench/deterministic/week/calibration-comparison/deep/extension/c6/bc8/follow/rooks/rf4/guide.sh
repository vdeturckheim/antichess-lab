#!/usr/bin/env bash
# Both pilot variants solve the same 16-move parent.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: guide.sh PILOT_SOURCE PILOT_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
: "${WDL:?provide absolute antichess table directories}"
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$1")
pilot=$(realpath "$2")
mkdir "$3";cd "$3"
key=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4c3c2h7g5a2a3g5e6
if [[ ${FRESH:-0} == 1 ]];then
    # Decode small exact trees into paths for the native graph completer.
    zstd -dc "$here/../proofs.zst" |awk -F '\t' -v k="$key" '
        index($1,k)==1 && length($1)==length(k)+4 {print;n++}END{if(n!=14)exit 1}' >fourteen
    zstd -dc "$here/rf4.zst" >seventeen
    leaves(){
        jq -Rr 'def tails: if (.children|length)==0 then "" else .children[]|.move+(.proof|tails) end;
          split("\t") | .[0]+(.[1]|fromjson|tails)' "$@"
    }
    zstd -dc "$here/../parent.plan.zst" >a4
    rook=${key}c1a1g4f4
    PILOT_PRUNE=5 "$pilot/pilot" "${rook}a1f1f4f1" 3 62100000 13 4 >forced 2>forced.log
    "$pilot/pilot" "$rook" 3 57300000 14 0 >direct 2>direct.log
    { leaves fourteen seventeen;cat a4 forced; } >new
    { leaves fourteen;cat a4 direct; } >direct-new
fi
for tag in '' direct-;do
    zstd -dc "$here/${tag}plan.zst" >"${tag}plan"
    if [[ ${FRESH:-0} == 1 ]];then cmp "${tag}new" "${tag}plan";fi
    bash "$src/complete.sh" "$pilot" "$key" "${tag}plan" 21200000 "${tag}run" 0
    cmp "${tag}run/verified/verify.sign" "$here/${tag}sign"
    zstd -dc "$here/${tag}strategy.zst" |cmp - "${tag}run/verified/1.dag"
done
