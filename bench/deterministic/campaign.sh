#!/usr/bin/env bash
# Linux, one deterministic d6 lane per non-overlapping seed file.
# The foreground worker keeps exclusive write access to its journal.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 5 ]] || { echo "usage: campaign.sh bin d6-48 workdir checked-hits.tsv.gz end_epoch" >&2; exit 2; }
bin=$(realpath "$1")
lane=$(realpath "$2")
work=$(realpath -m "$3")
archive=$(realpath "$4")
end=$5
[[ $end =~ ^[0-9]+$ && -x $lane/audit && -x $lane/reach-study/remap && -s $lane/seed ]]
d=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$work"
cd "$work"
exec 8>lock
flock -n 8
unset FISH BOOK PREVIOUS
export HINTS=$work/hints.tsv PASSES=2
if [[ ! -f start/COMPLETE ]]; then
    awk -F'\t' 'FILENAME==ARGV[1]{a[$1];next} substr($1,1,21) in a' "$lane/seed" "$d/d6-open.txt" >roots
    [[ -s roots ]]
    awk -F'\t' 'FILENAME==ARGV[1]{a[$1]=$0;next}{print a[$1]}' "$d/results/d6-hints.tsv" roots >hints.tsv
    gzip -dc "$archive" "$d"/results/cut/{A,B,C,D}.tsv.gz "$d"/results/pairs/{A,B,C,D}.tsv.gz >initial.tsv
    # Create a complete first checkpoint before publishing it.
    tmp=$(mktemp -d init.XXXXXXXX)
    BOOK="$work/initial.tsv" bash "$d/round.sh" "$bin" roots "$tmp/start" 0
    cat "$d"/results/{singleton,pairs}.txt >"$tmp/start/tried.txt"
    mv -T "$tmp/start" start
    rmdir "$tmp"
fi
previous=start
for ((i=1; ; ++i));do
    target=round.$i
    if [[ ! -e $target/COMPLETE ]];then
        [[ ! -f STOP && ! -f "$lane/STOP48" ]] || break
        left=$((end-$(date +%s)))
        (( left>150 )) || break
        (( $(df -Pk .|awk 'END{print $4}')>130000000 )) || break
        if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)<47000000 ));then
            sleep 10
            i=$((i-1))
            continue
        fi
        tmp=$(mktemp -d pending.XXXXXXXX)
        echo "begin $i $(date +%s)"
        PREVIOUS="$work/$previous" timeout -k 10 "$((left-15))" bash "$d/round.sh" "$bin" roots "$tmp/out" 32 13000000 2
        mv -T "$tmp/out" "$target"
        rmdir "$tmp"
    fi
    [[ -s $target/tasks.txt ]] || break
    if [[ ! -f $target/SUBMITTED ]];then
        (
            cd "$target"
            # Previous evidence was already offered. Submit only new keys.
            awk -F'\t' 'FILENAME==ARGV[1]{old[$1]=1;next} !old[$1]++' hits.tsv composed.tsv search/proofs.tsv >fresh
            echo "complete $i $(date +%s) $(wc -l <tasks.txt) $(wc -l <fresh) $(wc -l <verified.tsv)"
            if [[ -s fresh ]];then
                "$bin/check" <fresh >signs
                "$lane/audit" <fresh >opened
                cmp signs opened
                attempt=$(mktemp -d submit.XXXXXXXX)
                cd "$attempt"
                bash "$d/../cluster/critical/reuseaudit/rescue.sh" "$lane" "$lane/reach-study/remap" "$lane/audit" d6 ../fresh --stage
                cd ..
            fi
            touch SUBMITTED
        )
    fi
    previous=$target
done
echo "stop $previous $(date +%s)"
