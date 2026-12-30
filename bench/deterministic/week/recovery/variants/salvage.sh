#!/usr/bin/env bash
# Recover witnesses for immediate parents of earlier scouting alternatives.
# Each argument names a shared lane, or a single track with cache.db.
set -euo pipefail
export LC_ALL=C
shopt -s nullglob
[[ $# -ge 3 ]]
w=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
shift 2
n=0
dual(){
    if [[ ! -s $1 ]];then : >"$1.signs";return;fi
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
one(){
    local db=$1
    shift
    (( $# )) || return 0
    n=$((n+1))
    mkdir "$out/$n"
    (
        cd "$out/$n"
        printf '%s\n' "$db" >destination
        awk 'FNR==1{
            d=FILENAME; sub(/gpu\/proofs.tsv.signs$/,"",d)
            for(k in v)delete v[k]
            f=d "cpu/variants"
            while((getline row<f)>0){split(row,a);v[a[1]]=a[2]}
            close(f)
        }
        ($1 in v) && $2==-1 {print $1,v[$1]}' "$@" >pairs
        [[ -s pairs ]] || exit 0
        cut -d' ' -f1 pairs |sort -u >children
        cut -d' ' -f2 pairs |sort -u >parents
        "$w/book" "$db" probe <children >hits
        dual hits
        awk '$2!=-1{exit 1}' hits.signs
        "$w/book" "$db" probe <parents >before
        dual before
        "$w/combine" parents hits >won
        dual won
        awk '$2!=1{exit 1}' won.signs
        awk 'FILENAME==ARGV[1]{seen[$1];next}!($1 in seen)' before.signs won >novel
        dual novel
        printf '%s' "$n" >>../counts.tsv
        for f in pairs children parents hits before won novel;do
            printf '\t%s' "$(wc -l <"$f")" >>../counts.tsv
        done
        printf '\n' >>../counts.tsv
        if [[ ${INSTALL:-0} == 1 && -s novel ]];then
            "$w/book" "$db" add <novel
            "$w/book" "$db" probe <novel.signs >installed
            dual installed
            cut -f1 novel.signs |cmp - <(cut -f1 installed.signs)
            awk '$2!=1{exit 1}' installed.signs
        fi
        touch COMPLETE
    )
}
for arg in "$@";do
    lane=$(realpath "$arg")
    if [[ -s $lane/checked.db ]];then
        one "$lane/checked.db" "$lane"/x*/round.*/gpu/proofs.tsv.signs
    elif [[ -s $lane/cache.db ]];then
        one "$lane/cache.db" "$lane"/round.*/gpu/proofs.tsv.signs
    else echo "No existing library for $arg" >&2;exit 2;fi
done
touch "$out/COMPLETE"
