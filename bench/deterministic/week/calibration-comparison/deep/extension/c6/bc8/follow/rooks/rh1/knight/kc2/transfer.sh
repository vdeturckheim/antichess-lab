#!/usr/bin/env bash
# Replay three subgraphs under different histories of the two other White moves.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: transfer.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_LOG_SKIP
base=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2
kc=${base}c3c2
p=${kc}f7f5c1g1h2g1b
alt=${base}c1g1h2g1bc3c2f7f5
ra=${base}c1a1f7f5a1g1h2g1b
printf '%s\t1\n' "$kc" >manifest
zstd -dc "$here/strategy.zst" >1.dag
kids(){ echo "$1"|"$week/check" --positions|"$week/expand"|cut -c${#1}- |cut -f1 |cut -c2- |sort; }
pair(){
    local tag=$1 first=$2 second=$3
    printf '%s\n' "$first" "$second" |"$week/check" --positions >"$tag.positions"
    awk -v t="$tag" '
    NR==1{p=$2 FS $3 FS $4;c=$6;if($5!="-")exit 1}
    NR==2{if(p!=$2 FS $3 FS $4||$6!=c||$5!=(t=="rg1"?"f6":"-"))exit 1}
    END{if(NR!=2)exit 1}' "$tag.positions"
    kids "$first" >"$tag.moves"
    kids "$second" |cmp - "$tag.moves"
    echo "$first" >>original
    printf '%s\t1\n' "$second" >>alternate
}
pair rg1 "$p" "$alt"
pair b2 "${p}c2b2" "${ra}c3b2"
pair b3 "${p}c2b3" "${ra}c3b3"
"$week/join" --forest "$kc" /dev/null /dev/null targets manifest . <original >status
awk 'NF!=3||$2!=1||$3!=0{exit 1}END{if(NR!=3)exit 1}' status
for c in verify-dag verify-dag-bits;do
    "$week/$c" targets <alternate >"$c.tsv"
done
cmp verify-dag.tsv verify-dag-bits.tsv
awk 'NF!=6||$2!=(NR==1?-1:1){exit 1}END{if(NR!=3)exit 1}' verify-dag.tsv
cat verify-dag.tsv
