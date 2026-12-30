#!/usr/bin/env bash
# Reconsider the owner's most recent promotion before each remaining gap.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: rollback.sh PILOT_BIN RUN_DIRECTORY NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set WDL to the local table directories}"
pilot=$(realpath -e "$1/pilot")
r=$(realpath -e "$2")
export PILOT_SIDE=${PILOT_SIDE:-white}
[[ $PILOT_SIDE == white || $PILOT_SIDE == black ]] || exit 2
export WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIGN=1
mkdir -- "$3"
cd "$3"
: >no-promotion
# The original draft contains full legal histories. A promotion suffix
# 'b' can be distinguished from a b-file move by looking one byte ahead.
awk -v owner="$PILOT_SIDE" '
    {last=0; ply=0
     for (i=2; i<=length($1); ++ply) {
        if (substr($1,i,4)!~/^[a-h][1-8][a-h][1-8]$/) exit 1
        extra=substr($1,i+4,1)~/^[kqrbn]$/ && substr($1,i+5,1)!~/[1-8]/
        if (extra && (ply%2)==(owner=="black")) last=i
        i+=4+extra
     }
     if(last) print substr($1,1,last-1); else print $1 >"no-promotion"}
' "$r/gaps" |sort -u >prefixes
printf 'id\tpaths\texpanded\tused\treused\telapsed_s\tuser_s\tpeak_kib\tstatus\n' >counts.tsv
: >proposals
i=0
while read -r key; do
    ((++i))
    rc=0
    /usr/bin/time -o "$i.time" -f '%e %U %M %x' \
        "$pilot" "$key" 4 8700000 13 4 >"$i.plan" 2>"$i.log" || rc=$?
    counts=$(awk -F'\t' 'NF==7 && $1~/^[0-9]+$/{print $3 "\t" $4 "\t" $5;exit}' "$i.log")
    [[ -n $counts ]] || { cat "$i.log" >&2; exit 1; }
    if ((rc==0)); then
        [[ -s $i.plan ]]
        cat "$i.plan" >>proposals
    fi
    printf '%s\t%s\t%s\t%s\n' "$i" "$(wc -l <"$i.plan")" "$counts" \
        "$(tail -1 "$i.time" |tr ' ' '\t')" >>counts.tsv
done <prefixes
cat counts.tsv
echo 'These are separate proposals. A new completion and both checks are required.'
