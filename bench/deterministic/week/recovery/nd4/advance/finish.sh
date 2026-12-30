#!/usr/bin/env bash
# Rebuild the selected 2.d4 strategy from scratch and try each
# additional proof under all relevant legal move orders.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
shift 2
bash "$p/prepare.sh" "$w" "$out/source" 2 >"$out/initial"
cd "$out"
root=xc2c4b8c6d2d4
awk -v r="$root" '{k=$1;while(length(k)>=length(r)){
    print k;k=substr(k,1,length(k)-4)
}}' source/paths |sort -u >keys
: >fresh
for f in "$@";do
    [[ $f == /* && -s $f ]]
    gzip -dc -- "$f" >one
    [[ $(wc -l <one) == 1 ]]
    awk -F '\t' 'FILENAME==ARGV[1]{ok[$1];next}
        FNR!=1 || NF!=2 || !($1 in ok){exit 1}' keys one
    cat one >>fresh
done
dual(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
if [[ -s fresh ]];then
    dual fresh
    "$w/book" source/checked.db add <fresh
fi
"$w/book" source/checked.db probe <keys >hits
dual hits
"$w/combine" keys hits >parents
if [[ -s parents ]];then dual parents;fi
cat hits parents |awk '!s[$1]++' >tree
dual tree
awk -v r="$root" '$1==r' tree >candidate
if [[ -s candidate ]];then
    dual candidate
    gzip -nc candidate >root.tsv.gz
    cat candidate.signs
else
    echo OPEN
fi
touch COMPLETE
