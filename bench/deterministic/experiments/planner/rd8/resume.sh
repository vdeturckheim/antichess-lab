#!/usr/bin/env bash
# Feed completed GPU searches into the resident CPU planner. Each directory
# describes a whole layer history. Carry the certificates over, but allow
# the CPU to retry GPU misses and recompute every ancestor it can.
set -euo pipefail
umask 077
export LC_ALL=C
b=$(realpath "$1")
audit=$(realpath "$2")
mkdir -- "$3"
w=$(realpath "$3")
shift 3
(( $# ))
touch "$w/MIGRATING"
for run in "$@";do
    test -e "$run/COMPLETE"
    cat "$run/book" >>"$w/proposals"
    cat "$run/prior" >>"$w/positions"
    cat "$run"/round.*/roots >>"$w/requests"
done
cd "$w"
sort -u requests >roots
# Work only on validated histories. A promotion has five UCI bytes.
cut -f1 positions |sort -u |"$b/check" --positions >validated
sort -u positions |cmp - validated
awk '{
    k=$1
    while(length(k)>1 && !(k in seen)){
        print k
        seen[k]++
        k=substr(k,1,length(k)-(k~/[0-9]$/?4:5))
    }
}' validated |sort -u |"$b/check" --positions >positions.tsv
"$b/graft" proposals positions.tsv >base.tsv
if [[ -s base.tsv ]];then
    "$b/check" <base.tsv >verified
    "$audit" <base.tsv |cmp - verified
fi
touch tried.txt hints.tsv followup
wc -l roots positions.tsv base.tsv
touch PREPARED
