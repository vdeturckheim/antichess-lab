#!/usr/bin/env bash
# Run in lane/pull. Same epoch and interval on every rank.
set -euo pipefail
umask 077
ulimit -c 0
rank=$1 start=$2 end=$3
[[ $rank =~ ^[0-3]$ && $start =~ ^[0-9]+$ && $end =~ ^[0-9]+$ && -n $HOSTS ]]
exec 8>lean.lock
flock -n 8
export FRONTIER_QUEUE=1 FRONTIER_MERGE=1 FRONTIER_TT=1
export QUEUE_BUDGET=${QUEUE_BUDGET:-4000000}
touch tried-live
round(){
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>42000000 ))
    (( $(df -Pk .|awk 'END{print $4}')>40000000 ))
    cd "$(mktemp -d lean.XXXXXXXX)"
    echo "dir ${PWD##*/}"
    mkdir merged stage
    for f in server request gpu cold plain search.db .frontier;do ln -s "../../$f" .;done
    cp ../run-pull.sh run.sh
    [[ -x ../audit-gains ]]
    # Advisory inputs only. An interrupted refresh must not strand the peers.
    for attempt in 1 2;do
        if timeout 12 ../rank48 ../../latest.tsv ../../trees-joined/todo.tsv ../tried-live 384 96 >candidate;then
            mv candidate local
            break
        fi
    done
    if [[ ! -s local ]];then
        echo "using seed"
        head -1 ../../seed >local
    fi
    [[ -s local ]]
    echo "ready $(date +%s)"
    timeout -k 5 75 ../pool rdma "$rank" "$port" pool 192 >metrics
    cat metrics
    awk -F'\t' 'FILENAME=="tasks"{f[$1]=$2;next}
      FILENAME=="merged/certificates.tsv"{s[f[$1]]=$2;next}
      $2 in s && length($1)<=216{print $1"\t"s[$2]}' tasks merged/certificates.tsv local >checked
    # Replay after remapping, including the entire history from 1.c4.
    count=$(wc -l <checked)
    if ((count));then
        # One path-dependent rejection must not discard other certificates.
        guarded=0
        while IFS=$'\t' read -r key json;do
            [[ $key =~ ^xe8d8[a-h1-8nrbqk]*$ ]] || exit 2
            if printf '%s\t%s\n' "$key" "$json" | ../audit-gains 1 >row 2>diagnostic;then
                cat row >>accepted.csv
                printf '%s\n' "$json" >"stage/$key.json"
            else
                cat diagnostic >>replay
                if grep -qx 'prefix draw risk' diagnostic;then guarded=$((guarded+1));fi
                echo "$key" >>rejected
            fi
        done <checked
        [[ -s accepted.csv || $guarded == "$count" ]]
        shopt -s nullglob
        for file in stage/*.json;do
            dest="../../incoming/${file##*/}"
            ln "$file" "$dest" 2>/dev/null || [[ -s $dest || -s ../../trees/${file##*/} ]]
        done
    fi
    cut -f1 local >>../tried-live
    wc -l local checked
    gzip -1 checked
    rm -rf stage work.???????? merged verified
}
for ((i=0,t=start;t+150<end;i++,t+=150));do
    [[ ! -e STOP.lean ]] || break
    delay=$((t-$(date +%s)))
    if ((delay>0));then sleep "$delay";fi
    [[ ! -e STOP.lean ]] || break
    (( $(date +%s)<t+30 )) || continue
    port=$((43100+i))
    echo "round $i $(date +%s)"
    set +e
    (set -e;round)
    status=$?
    set -e
    echo "status $status $(date +%s)"
done
