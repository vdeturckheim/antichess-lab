#!/usr/bin/env bash
# Resume independent 1...Nc6 attempts on one worker. Run after repair.sh
# stops, in a dedicated local workspace. The parent supplies a hard timeout.
set -euo pipefail
export LC_ALL=C REPAIR_EXPORT=1 SCOUT_PARENTS=0
umask 077
p=$(cd "$(dirname "$0")" && pwd)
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
if [[ -n ${TRACK_FILE:-} ]];then
    mapfile -t moves <"$TRACK_FILE"
    ((${#moves[@]}))
    printf 'xc2c4b8c6%s\n' "${moves[@]}" |"$w/check" --positions >/dev/null
fi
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
# Retain all checked trees but only change the active strategy when a
# refinement fits the current outstanding work budget.
refine(){
    local original=$use option prior best count
    prior=$(wc -l <"$original/gaps")
    best=$prior
    # Try the complete proposal first. Fall back to short, supported
    # cuts and then pure book reuse if the full proposal increases work.
    local -a options
    case ${RECOVERY_POLICY:-bounded} in
        raw) options=(full);;
        short) options=(rebuilt reused);;
        bounded) options=(full rebuilt reused);;
        *) echo 'Invalid recovery policy' >&2;return 2;;
    esac
    for option in "${options[@]}";do
        cp "$original/graph" "$run/next-graph"
        if [[ $option != reused ]];then
            awk -v full="$option" 'FILENAME==ARGV[1]{
                    if(FNR>1&&!$8&&(full=="full"||($6>0&&$7<=4))) ok[$1]=1;next
                }
                {for(k in ok)if(index($1,k)==1){print $1;break}}' \
                "$run/cut"/{run.tsv,proved,gaps} |"$w/join" --safe |
                awk 'length($1)<=204&&++n<=16000{print $1,0}' >>"$run/next-graph"
            if cmp -s "$original/graph" "$run/next-graph";then continue;fi
        fi
        PRIOR_GRAPH=$run/next-graph "$w/repair" "$db" "$key" "$mode" 0 1 16 "$deadline" "$run/$option"
        ingest "$run/$option/internal.tsv"
        count=$(wc -l <"$run/$option/gaps")
        if [[ -s $run/$option/win.tsv || ${RECOVERY_POLICY:-bounded} == raw ]] || (( count<=best && $(wc -l <"$run/$option/graph")<=260000 ));then
            use=$run/$option
            best=$count
            if [[ -s $use/win.tsv ]] || ((best<prior));then break;fi
        fi
    done
    printf '%s\t%s\t%s\n' "$prior" "$(wc -l <"$use/gaps")" "${use##*/}" >"$run/choice"
}
attempt(){
    local key=xc2c4b8c6$1
    mkdir -p "$base/$key"
    cd "$base/$key"
    local db=$PWD/cache.db
    if [[ ${SHARED_BOOK:-0} == 1 ]];then db=$base/checked.db;fi
    local wave mode cap profile cpu_limit run use s last
    local -a budgets=(8200000 18000000 33000000 58000000)
    local -a profiles=(16 14 13 16)
    local -a policies=(counter128 bands128 material128 negamax128)
    touch timeline
    wave=$((1+$(wc -l <timeline)))
    export wave
    case ${PRIMARY_SIDE:-black} in
        black) mode=black;if ((wave%5==0));then mode=white;fi;;
        white) mode=white;if ((wave%5==0));then mode=black;fi;;
        *) echo 'Invalid PRIMARY_SIDE' >&2;return 2;;
    esac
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
                cp "$s/graph" "$mode.plan"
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
        candidates(){
            awk '{print FNR*(FILENAME==ARGV[1]?1:3),$1}' "$use/gaps" "$use/variants" |
                sort -k1,1n -k2,2 |awk '!seen[$2]++{print $2}'
        }
        if [[ -n ${ROTATE_EPOCH:-} ]];then
            candidates |bash "$p/rotation/select.sh" "$PWD" "$wave" "$mode" "$ROTATE_EPOCH" "$run" >"$run/keys"
        else
            candidates |awk 'NR<=300' >"$run/keys"
        fi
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
    # Opt-in bounded CUDA pass on disjoint missing subtrees. Results
    # re-enter the ordinary checked book. The graph is only a proposal.
    if [[ ${RECOVER:-0} == 1 && ${USE_GPU:-1} == 1 && -s $use/gaps && ! -s $use/win.tsv ]] &&
       ((wave%3==1 && $(date +%s)<deadline-30)) && headroom;then
        "$w/join" --safe <"$use/gaps" |awk 'length($1)<=181&&++n<=64' >"$run/probe"
        if [[ -s $run/probe ]];then
            if "$w/cut" 512000 4 "$mode" 32768 "$run/cut" <"$run/probe" >"$run/recovered";then
                ingest "$run/cut/roots"
                ingest "$run/cut/proved"
                if [[ -s $run/cut/proved || -s $run/cut/roots ]];then
                    refine
                fi
            else
                touch "$run/CUT_FAILED"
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
    for s in "$run"/{cpu,after}/{graph,internal.tsv} "$run"/gpu/proofs.tsv "$run/retired" "$run"/cut/{gaps,proved,roots} "$run"/{full,rebuilt,reused}/{graph,internal.tsv} "$run/next-graph";do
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
