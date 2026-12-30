#!/usr/bin/env bash
# Continue one completed, closed fresh.sh job in a new directory.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_GROUP=0
unset WDL WDL_PIECES PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# == 4 ]] || { echo "usage: extend.sh WEEK_TOOLS OWNER FRESH_JOB NEW_DIR" >&2; exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
base=$(realpath "$3")
[[ -s $base/total && ! -s $base/empty.db-wal && ! -s $base/attempt/win.tsv ]]
read -r root side _ <"$base/attempt/report"
[[ $root == xc2c4b7b5c4b5d7d6???? && $side == black && $root == "${base##*/}" ]]
mkdir "$4"
cd "$4"
cp "$base/empty.db" more.db
"$w/book" more.db check
prior=$base/attempt
end=$(( $(date +%s)+780 ))
i=0
for policy in counter128 negamax128 bands128 material128;do
    (( $(date +%s)<end )) || break
    i=$((i+1))
    mkdir "$i"
    awk 'length($1)<=241 && n<96{print $1; n++}' "$prior/gaps" >"$i/keys"
    if [[ -s $i/keys ]];then
        "$w/check" --positions <"$i/keys"|awk '{print $0"\t"($3=="b"?1:-1)"\t1"}' >"$i/jobs"
        SCOUT_POLICY=$policy "$w/scout" "$owner" "$w/check" "$w/bits" "$i/batch" 16000000 <"$i/jobs"
        "$w/book" more.db add <"$i/batch/proofs.tsv"
    fi
    PRIOR_GRAPH="$prior/graph" "$w/repair" more.db "$root" black 14 64000000 16 "$end" "$i/save" 2>"$i/trace"
    prior=$PWD/$i/save
    cat "$prior/report"
    if [[ -s $prior/win.tsv ]];then
        "$w/check" <"$prior/win.tsv" >signed
        "$w/bits" <"$prior/win.tsv"|cmp - signed
        awk -v k="$root" '$1!=k||($2!=1&&$2!=-1){exit 1}END{if(NR!=1)exit 1}' signed
        cat signed
        break
    fi
done
"$w/book" more.db check
