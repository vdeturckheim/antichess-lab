#!/usr/bin/env bash
# After settlement, try every subproof from newly settled positions at
# missing fourth moves. Follow each destination from the initial board.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
db=$(realpath "$2")
seed=$(realpath "$3")
prior=$(realpath "$4")
compare(){
    awk 'FILENAME==ARGV[1]{a[$1]=$2;next}
      !($1 in a) || (a[$1] && a[$1]!=$2){exit 1}
      $2 && !a[$1]{print $0}' "$prior" status.tsv >gain
}
compare
: >donors
: >transfers
while [[ -s gain && -s gates.tsv ]];do
    awk 'FILENAME==ARGV[1]{known[$1];next}!($1 in known){print $1}' donors gain >fresh
    [[ -s fresh ]] || break
    cat fresh >>donors
    cut -f4 gates.tsv|sort -u|"$w/check" --positions >targets
    awk -F'\t' 'FILENAME==ARGV[1]{k[$1];next}$1 in k' fresh evidence.tsv |
        "$w/graft" - targets >matches
    [[ -s matches ]] || break
    "$w/check" <matches >verified
    "$w/bits" <matches|cmp - verified
    "$w/book" "$db" add <matches
    cat verified >>transfers
    "$w/settle" "$db" "$seed"
    "$w/check" <evidence.tsv >confirmed
    "$w/bits" <evidence.tsv |cmp - confirmed
    "$w/book" "$db" add <evidence.tsv
    compare
done
