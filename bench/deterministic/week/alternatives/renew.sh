#!/usr/bin/env bash
# Resume independent 1...Nc6 attempts on one worker. Run after repair.sh
# stops, in a dedicated local workspace. The parent supplies a hard timeout.
set -euo pipefail
export LC_ALL=C REPAIR_EXPORT=1 SCOUT_PARENTS=0
umask 077
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir -p "$3"
base=$(realpath "$3")
rank=$4
deadline=$5
[[ $rank =~ ^[0-3]$ && $deadline =~ ^[0-9]+$ ]]
exec 7>"$base/renew.lock"
flock -n 7
unset PRIOR_GRAPH NOMINATIONS
case $rank in
    0) moves=(g2g4);;
    1) moves=(d1b3 c4c5);;
    2) moves=(d1a4 b2b4);;
    3) moves=(d1c2 d2d4);;
esac
headroom(){
    local ram disk
    ram=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
    disk=$(df -Pk "$base"|awk 'END{print $4}')
    ((ram>=${MIN_RAM_KB:-41500000} && disk>=${MIN_FREE_KB:-158000000}))
}
ingest(){
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.signs"
        "$w/bits" <"$1" |cmp - "$1.signs"
        "$w/book" "$db" add <"$1"
    fi
}
publish(){
    ingest "$1"
    awk -v k="$key" 'NR!=1||$1!=k||($2!=1&&$2!=-1){exit 1}END{if(NR!=1)exit 1}' "$1.signs"
    gzip -nc "$1" >"$key.tmp"
    mv -T "$key.tmp" verdict.gz
    cat "$1.signs"
}
attempt(){
    local key=xc2c4b8c6$1
    mkdir -p "$base/$key"
    cd "$base/$key"
    local db=$PWD/cache.db
    local wave mode cap profile cpu_limit run use s last
    local -a budgets=(8200000 18000000 33000000 58000000)
    local -a profiles=(16 14 13 16)
    local -a policies=(counter128 bands128 material128 negamax128)
    touch timeline
    wave=$((1+$(wc -l <timeline)))
    export wave
    mode=black
    if ((wave%5==0));then mode=white;fi
    cap=${budgets[(wave-1)%4]}
    profile=${profiles[(wave-1)%4]}
    export SCOUT_POLICY=${policies[(wave-1)%4]}
    cpu_limit=$(( $(date +%s)+${SLICE_SECONDS:-55} ))
    if ((cpu_limit>deadline));then cpu_limit=$deadline;fi
    run=$(mktemp -d "$PWD/incomplete.XXXXXXXX")
    if ((wave==1));then
        for s in 4 3 2 1;do
            if [[ -s $s/win.tsv ]];then publish "$s/win.tsv";return;fi
            if [[ -s $s/report && -s $s/graph ]];then
                cp "$s/graph" black.plan
                break
            fi
        done
    fi
    unset PRIOR_GRAPH
    if [[ -s $mode.plan ]];then export PRIOR_GRAPH=$PWD/$mode.plan;fi
    "$w/repair" "$db" "$key" "$mode" "${STEPS:-21}" "$cap" "$profile" "$cpu_limit" "$run/cpu" 2>"$run/trace"
    use=$run/cpu
    ingest "$use/internal.tsv"
    # Interleave variations with missing replies to allow early changes
    # of plan when an existing continuation becomes very expensive.
    if [[ ! -s $use/win.tsv && ${USE_GPU:-1} == 1 && $(date +%s) -lt $((deadline-30)) ]] && headroom;then
        awk 'length($1)<=209{print FNR*(FILENAME==ARGV[1]?1:3),$1}' "$use/gaps" "$use/variants" |
            sort -k1,1n -k2,2 |awk '!seen[$2]++&&++n<=300{print $2}' >"$run/keys"
        if [[ -s $run/keys ]];then
            "$w/check" --positions <"$run/keys"|awk -v s="$mode" '{print $0"\t"($3==substr(s,1,1)?1:-1)}' >"$run/tasks"
            if "$w/scout" "$owner" "$w/check" "$w/bits" "$run/gpu" 96000,640000,4100000 <"$run/tasks";then
                ingest "$run/gpu/proofs.tsv"
                if [[ -s $run/gpu/proofs.tsv ]];then
                    PRIOR_GRAPH=$use/graph "$w/repair" "$db" "$key" "$mode" 0 1 16 "$deadline" "$run/after"
                    use=$run/after
                    ingest "$use/internal.tsv"
                fi
            else
                touch "$run/GPU_FAILED"
            fi
        fi
    fi
    if [[ -s $use/win.tsv ]];then
        publish "$use/win.tsv"
    elif [[ $(wc -l <"$use/graph") -le 260000 ]] && awk '$3==0{exit 1}' "$run/cpu/report";then
        cp "$use/graph" "$mode.next"
        mv -T "$mode.next" "$mode.plan"
    else
        # Keep the verified library on a restart. Retire the proposal only.
        if [[ -f $mode.plan ]];then mv -T "$mode.plan" "$run/retired";fi
    fi
    awk -v n="$wave" -v when="$(date +%s)" 'BEGIN{OFS="\t"}
        FILENAME==ARGV[1]{steps=$3;next}{$3=steps;print when,n,$0}' "$run/cpu/report" <(cat "$use/report") >>timeline
    tail -1 timeline
    for s in "$run"/{cpu,after}/{graph,internal.tsv} "$run"/gpu/proofs.tsv "$run/retired";do
        if [[ -s $s ]];then zstd -q -T1 -2 --rm "$s";fi
    done
    last=${run##*.}
    mv -T "$run" "round.$wave.$last"
}
cycles=0
while [[ ! -e $base/STOP && $(date +%s) -lt $((deadline-30)) ]];do
    jobs=0
    for move in "${moves[@]}";do
        if [[ -f $base/xc2c4b8c6$move/verdict.gz ]];then continue;fi
        jobs=$((jobs+1))
        if [[ -e $base/STOP || $(date +%s) -ge $((deadline-30)) ]];then break;fi
        if headroom;then (attempt "$move");else sleep 45;fi
    done
    cycles=$((cycles+1))
    if ((jobs==0 || cycles>=${MAX_CYCLES:-10000}));then break;fi
done
