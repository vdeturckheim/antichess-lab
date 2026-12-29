#!/usr/bin/env bash
# Private directory lane/pull on each worker. All ranks use the same start time.
set -euo pipefail
ulimit -c 0
umask 077
rank=$1 start=$2 end=$3
[[ $rank =~ ^[0-3]$ && $start =~ ^[0-9]+$ && $end =~ ^[0-9]+$ && -n $HOSTS ]]
exec 8>pull.lock
flock -n 8
export FRONTIER_QUEUE=1 FRONTIER_MERGE=1 FRONTIER_TT=1
round(){
    for attempt in {1..15};do
        (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>42000000 )) && break
        sleep 1
    done
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>42000000 ))
    (( $(df -Pk .|awk 'END{print $4}')>40000000 ))
    work=$(mktemp -d queue.XXXXXXXX)
    cd "$work"
    # round runs in its own subshell. Discard only this round's copied
    # inputs, including after a failed snapshot, empty selection or timeout.
    # Retain checked, merged, replay logs and any recovered proof artifacts.
    snapshot_dir=$PWD/private
    trap 'rm -f -- "$snapshot_dir"/{latest.tsv,children.tsv,all.tsv,certificates.tsv}' EXIT
    mkdir merged stage private
    for f in server request gpu cold plain search.db .frontier;do ln -s "../../$f" .;done
    cp ../run-pull.sh run.sh
    src=../..
    ready=0
    for attempt in {1..8};do
        files=("$src"/{latest.tsv,trees-joined/children.tsv,all.tsv,trees/certificates.tsv})
        before=$(stat -c '%s %y' "${files[@]}")
        cp --reflink=auto "${files[@]}" private/
        if [[ $before == "$(stat -c '%s %y' "${files[@]}")" && -s private/children.tsv && -s private/latest.tsv ]];then
            ready=1
            break
        fi
        sleep 1
    done
    ((ready))
    if [[ -x ../rank48 ]];then
        ../rank48 private/latest.tsv private/children.tsv ../tried 384 "${RESERVE:-0}" >local
    else
        TACTICAL=1 ../close private/latest.tsv private/children.tsv 1536 >candidate
        awk -F'\t' 'FILENAME==ARGV[1]{seen[$1]=1;next}!seen[$1]++{print;if(++n==384)exit}' ../tried candidate >local
    fi
    [[ -s local ]]
    timeout 200 ../pool rdma "$rank" "$port" pool 192 >metrics
    cat metrics
    # Map by exact FEN. Regenerate and replay local parents without touching the worker.
    awk -F'\t' 'FILENAME=="tasks"{f[$1]=$2;next}
      FILENAME=="merged/certificates.tsv"{s[f[$1]]=$2;next}
      $2 in s{print $1"\t"s[$2]}' tasks merged/certificates.tsv local >checked
    cat checked >>private/certificates.tsv
    cat private/all.tsv local | ../lift.base private joined "$src/seed" 2>replay
    awk -F'\t' 'NR==FNR{if(!$2)a[$1]=$7;next}
      ($1 in a)&&$2&&$7==a[$1]&&$6~/^joined\/x[a-h1-8nrbqk]+\.json$/{print $6}' \
      private/latest.tsv joined/status.tsv >delta
    while read -r file;do
      dest="$src/incoming/${file##*/}"
      ln "$file" "$dest" 2>/dev/null || [[ -s $dest ]]
    done <delta
    cut -f1 local >>../tried
    wc -l local checked delta
    # All files here are scratch copies created by this invocation.
    rm -rf private stage work.???????? merged
    rm -f joined/{children,todo,status}.tsv
    gzip -1 checked
}
touch tried
for ((i=0,t=start;t+300<end;i++,t+=600));do
    [[ ! -e STOP ]] || break
    delay=$((t-$(date +%s)))
    if ((delay>0));then sleep "$delay";fi
    [[ ! -e STOP ]] || break
    (( $(date +%s)<t+50 )) || continue
    port=$((40300+i))
    echo "round $i $(date +%s)"
    set +e
    (set -e;round)
    status=$?
    set -e
    echo "status $status"
done
