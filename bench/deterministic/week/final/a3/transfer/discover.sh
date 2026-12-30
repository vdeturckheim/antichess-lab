#!/usr/bin/env bash
# Rebuild the proof rows with a single native CPU worker.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: discover.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2";cd "$2"
root=xc2c4b7b5c4b5d7d6a2a4c8h3g1h3g7g5h3g5
kids(){ echo "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort; }
trial(){
    local key=$1 owner=$2 cap=$3 name=$4 scale=${5:-4}
    "$w/jobs/split" "$key" "$owner" "$cap" 14 "$scale" 12 "$name.open" >"$name.tsv" 2>"$name.log"
}
keep(){
    local f=$1 key=$2
    awk -v k="$key" '$1==k{print;n++}END{if(n!=1)exit 1}' "$f" >>rows
}
kids "$root" >all
while read -r k;do
    m=${k#"$root"}
    trial "$k" white 1100000 "first-$m"
    case "$m" in
      b8a6|b8c6|d8d7) ;;
      b8d7)
        trial "$k" white 26000000 second-d7
        keep second-d7.tsv "$k";;
      d8c8)
        trial "$k" white 26000000 qc8
        [[ $(wc -l <qc8.open) == 3 ]]
        target=$(head -1 qc8.open)
        trial "$target" white 13900000 fill 5
        # These three histories meet. Recheck each replacement before joining.
        awk 'NR==FNR{j=$2;next}{print $1 "\t" j}' fill.tsv qc8.open >reused
        "$w/check" <reused >reused.sig
        "$w/bits" <reused |cmp - reused.sig
        cat qc8.tsv reused >sub
        awk '{for(i=41;i<length($1);i+=4)print substr($1,1,i)}' sub |sort -u >parents
        "$w/combine" parents sub >whole
        keep whole "$k";;
      *) keep "first-$m.tsv" "$k";;
    esac
done <all
for m in g5h7d7b5a4b5 g5f7d7b5a4b5 g5f7d7b5f7d6 g5f7d7b5f7h8 g5h7d7b5h7f8;do
    k=${root}d8d7$m
    trial "$k" black 3500000 "$m"
    keep "$m.tsv" "$k"
done
for m in g5h7h8h7 g5f7e8f7;do
    k=${root}d8d7$m
    trial "$k" white 13700000 "$m"
    keep "$m.tsv" "$k"
done
sort rows >sorted
zstd -qdc "$d/proofs.zst" |cmp - sorted
"$w/check" <sorted |cmp - "$d/proofs.tsv"
"$w/bits" <sorted |cmp - "$d/proofs.tsv"
