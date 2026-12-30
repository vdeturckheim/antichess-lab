#!/usr/bin/env bash
# One process per worker. Hold a private lock and never replace the old
# campaign, its journals, or the GPU service while it owns the socket.
set -euo pipefail
umask 077
export LC_ALL=C OMP_NUM_THREADS=2
src=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
focus=$(realpath "$2")
owner=$focus/lane
lane=$focus/d6-48
vault=$(realpath "$focus/../cache27/vault")
until=$3
[[ $until =~ ^[0-9]+$ && -s seed && -s index && -s hints && -d current ]]
exec 9>coordinator.lock
flock -n 9
export LEAF_INDEX=$focus/db.bin LEAF_SHARDS=$vault/leaves RESIDENT_SLOTS=1800000000
[[ -s $LEAF_INDEX && -d $LEAF_SHARDS ]]
export MIN_FREE_KB=${MIN_FREE_KB:-135000000} MIN_RAM_KB=${MIN_RAM_KB:-36500000}
default_jobs=${WORKERS:-4}
export WORKERS=$default_jobs
# CUDA allocations on these machines come from the same RAM as the CPU.
# Unix socket presence or the server's RSS alone cannot attest to a warm arena.
arena_safe(){
    local pid mb line mem
    mem=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
    if ((mem>=MIN_RAM_KB+48500000));then return 0;fi
    [[ -S $owner/.frontier/socket ]] || return 1
    while read -r pid mb;do
        [[ $pid =~ ^[0-9]+$ && $mb =~ ^[0-9]+$ ]] || continue
        [[ $(readlink -f "/proc/$pid/exe") == "$owner/server" ]] || continue
        if ((mem>=MIN_RAM_KB+4000000 && mb>=41000));then return 0;fi
    done < <(nvidia-smi --query-compute-apps=pid,used_memory --format=csv,noheader,nounits |tr -d ,)
    return 1
}
echo "start $(date +%s) deadline $until workers $WORKERS"
keep_service(){
    (
        cd "$owner"
        exec 6>.frontier/start
        flock 6
        if flock -n .frontier/owner true;then
            rm -f .frontier/socket
            nohup setsid flock -n .frontier/owner ./server </dev/null >>.frontier/log 2>&1 6>&- 9>&- &
            for i in {1..120};do [[ -S .frontier/socket ]] && break; sleep .05;done
        fi
    )
}
refresh(){
    bash "$src/monitor/capture.sh" "$w/monitor" "$lane" captures || return 1
    (cd captures/latest && sha256sum --quiet --strict -c SHA256SUMS) || return 1
    "$w/book" pool.db add <captures/latest/proofs.tsv || return 1
    gzip -dc captures/latest/support.tsv.gz|"$w/book" pool.db add || return 1
    "$w/book" pool.db check
}
next_wave(){
    local n=1
    if [[ -s wave ]];then n=$(( $(<wave)+1 ));fi
    while [[ -d $(printf 'cpu/%07d' "$n") || -d $(printf 'gpu/%07d' "$n") ]];do n=$((n+1));done
    printf '%s\n' "$n" >wave.next
    mv -Tf wave.next wave
}
audit(){
    bash "$src/census.sh" "$w" >census.last 2>&1 || { echo "audit failed";return 1; }
    cat census/latest/counts >>timeline
    cat census/latest/counts
}
fails=0
refresh_at=0
exchange_at=0
normal_effort=${EFFORT:-18}
normal_steps=${STEPS:-152}
normal_cut=${CUT_BUDGETS:-32000,256000,2000000}
if [[ ! -s last_gain ]];then date +%s >last_gain;fi
policy(){
    local age=$((now-$(<last_gain))) code=$((seq%3))
    export PHASE=balanced EFFORT=$normal_effort STEPS=$normal_steps CUT_BUDGETS=$normal_cut
    if ((age>=900));then
        case $code in
            0) PHASE=black;;
            1) PHASE=deep;EFFORT=$((normal_effort+6));STEPS=$((normal_steps*3/2));;
            2) PHASE=switch;CUT_BUDGETS=64000,512000,4000000;;
        esac
    fi
    if ((age>=21600 && seq%4==0));then PHASE=black;fi
    if ((free<MIN_FREE_KB+45000000));then STEPS=$((normal_steps/2+1));fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$now" "$seq" "$age" "$PHASE" "$WORKERS" "$EFFORT" "$STEPS" "$free" "$mem" >>policy.tsv
}
while [[ ! -e STOP && ! -e "$w/STOP" ]];do
    now=$(date +%s)
    ((now<until-240)) || break
    free=$(df -Pk .|awk 'END{print $4}')
    mem=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
    if ((free<MIN_FREE_KB || mem<MIN_RAM_KB));then
        echo "headroom $now $free $mem";sleep 45;continue
    fi
    if ((now>=refresh_at));then
        if (set -eo pipefail;refresh) >capture.last 2>&1;then
            refresh_at=$((now+1800))
        else echo "snapshot unavailable $now";refresh_at=$((now+300));fi
    fi
    if ((now>=exchange_at));then
        if bash "$src/share.sh" "$w" "$vault" >exchange.last 2>&1;then
            exchange_at=$((now+1200))
        else echo "exchange delayed $now";exchange_at=$((now+300));fi
        audit || exit 1
        if [[ -f census/latest/REFUTED || -f census/latest/SOLVED ]];then break;fi
    fi
    next_wave
    seq=$(<wave)
    WORKERS=$default_jobs
    if ((now>=${SCALE_AFTER:-4102444800} && mem>=MIN_RAM_KB+9000000));then
        WORKERS=${MAX_WORKERS:-8}
    fi
    policy
    gpu=
    export USE_GPU=0
    if ((free>MIN_FREE_KB+15000000)) && arena_safe;then
        keep_service
        export USE_GPU=1
        bash "$src/slice.sh" "$w" "$owner" "$lane" "$until" "$seq" >>gpu.log 2>&1 &
        gpu=$!
    fi
    echo "wave $seq $now $free $mem jobs $WORKERS cuda $USE_GPU"
    rc=0
    GPU_PID=$gpu bash "$src/round.sh" "$w" "$owner" "$until" "$seq" >>cpu.log 2>&1 || rc=$?
    if [[ -n $gpu ]];then wait "$gpu" || echo "gpu retry $seq";fi
    if ((rc==3));then
        echo "no local work, exchanging results"
        bash "$src/share.sh" "$w" "$vault" || true
        audit || exit 1
        if [[ -f census/latest/REFUTED || -f census/latest/SOLVED ]];then break;fi
        sleep 300
        continue
    fi
    if ((rc));then
        fails=$((fails+1))
        echo "repair failed $seq $rc"
        if ((fails>=3));then sleep 90;else sleep 8;fi
        continue
    fi
    fails=0
    if [[ -s current/gain ]];then
        date +%s >last_gain.next
        mv -Tf last_gain.next last_gain
        cat current/gain
        exchange_at=0
    fi
    if awk '$2==-1{found=1}END{exit !found}' current/roots.tsv;then
        echo "White refutation candidate. Require independent opening audit."
        bash "$src/share.sh" "$w" "$vault" || true
        break
    fi
    if awk '$2==0{open++}END{exit open>0}' current/roots.tsv;then
        echo "All assigned roots have evidence. Require opening audit."
        exchange_at=0
    fi
    if [[ -n ${LAST_WAVE:-} && $seq -ge ${LAST_WAVE:-0} ]];then break;fi
done
if (( $(date +%s)<until-65 ));then
    bash "$src/share.sh" "$w" "$vault" || true
    audit || exit 1
fi
echo "stop $(date +%s)"
