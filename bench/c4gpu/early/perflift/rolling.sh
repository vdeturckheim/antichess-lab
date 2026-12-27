#!/usr/bin/env bash
# Alternate independent rank, spare and lift regressions. Run pinned to one
# spare CPU at low priority using nice, taskset and ionice on Linux.
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=1 OMP_NUM_THREADS=1
p=$(cd "$(dirname "$0")" && pwd)
rank=${PERFLAB:-$p/../perflab}
spare=${PERFSPARE:-$p/../perfspare}
worker=$(realpath "${1:?worker directory}")
out=$(realpath -m "${2:?new private output directory}")
deadline=${3:?absolute stop epoch}
next=${4:-$(date +%s)}
interval=${5:-1800}
[[ $out != "$worker" && $out != "$worker"/* && $interval -ge 900 ]] || exit 2
[[ -f $rank/monitor.sh && -f $spare/monitor.sh ]] || exit 2
mkdir -p "$out"
exec 9>"$out/rolling.lock"
flock -n 9
# Reclaim only snapshots marked as ours by a previous interrupted run.
for orphan in "$out"/.sample.??????;do
    if [[ -d $orphan && ! -L $orphan && -f $orphan/.rolling-owner ]];then
        rm -rf -- "$orphan"
    fi
done
tmp=
child=
discard(){
    if [[ -n $child ]];then
        kill -TERM "$child" 2>/dev/null || true
        wait "$child" || true
        child=
    fi
    if [[ -n $tmp && $tmp == "$out"/.sample.?????? ]];then
        rm -rf -- "$tmp"
        tmp=
    fi
}
trap discard EXIT
trap 'exit 130' INT HUP TERM
memory(){ awk '/MemAvailable/{print $2}' /proc/meminfo; }
space(){ df -Pk "$out" | awk 'END{print $4}'; }
record(){ echo "$now $stage $*" >>"$out/status"; }
sample(){
    local stage=$1 now available limit duration rc=0 pressure=0
    now=$(date +%s)
    duration=180
    if [[ $stage == lift ]];then duration=480;fi
    if [[ $stage == resident ]];then duration=870;fi
    (( now+duration+15 < deadline )) || return 0
    if [[ ! -f $worker/progress ]] ||
       (( now-$(stat -c %Y "$worker/progress")>600 ));then
        record stale;return 0
    fi
    available=$(memory)
    if (( available<68000000 || $(space)<180000000 )) ||
       ! awk '{exit !($1<18)}' /proc/loadavg;then
        record skipped_headroom;return 0
    fi
    limit=$((available-55000000))
    (( limit<=32000000 )) || limit=32000000
    if [[ $stage == lift || $stage == resident ]];then
        local archive graph factor=24
        if [[ $stage == resident ]];then factor=46;fi
        archive=$(stat -c %s "$worker/trees/certificates.tsv" || echo 0)
        graph=$(stat -c %s "$worker/all.tsv" || echo 0)
        if (( graph==0 || archive/1024+graph/1024*factor+1500000>limit ));then
            record skipped_size;return 0
        fi
    fi
    tmp=$(mktemp -d "$out/.sample.XXXXXX")
    touch "$tmp/.rolling-owner"
    local command
    case "$stage" in
        rank) command=(bash "$rank/monitor.sh" "$worker" "$tmp/check" "$((now+300))" 900);;
        spare) command=(bash "$spare/monitor.sh" "$worker" "$tmp/check" "$((now+300))" 900);;
        resident) command=(bash "$p/capture-pair.sh" "$worker");;
        lift) command=(bash "$p/compare.sh" "$worker" 1);;
        *) exit 2;;
    esac
    (
        export TMPDIR="$tmp"
        ulimit -c 0
        ulimit -v "$limit"
        exec timeout -k 5 "$duration" "${command[@]}"
    ) >"$tmp/sample.csv" 2>"$tmp/sample.log" &
    child=$!
    while kill -0 "$child" 2>/dev/null;do
        if [[ -e $out/stop ]] || (( $(memory)<45000000 || $(space)<125000000 ));then
            pressure=1
            kill -TERM "$child" 2>/dev/null || true
            break
        fi
        sleep 5
    done
    wait "$child" || rc=$?
    child=
    if (( pressure ));then record interrupted
    elif ((rc==124 || rc==137));then record timeout
    elif ((rc==75));then record changed_input
    elif ((rc));then
        record "failed $rc"
        # Keep a short, private diagnostic only. The snapshot is disposable.
        tail -c 4096 "$tmp/sample.log" >"$out/failure.log"
        if [[ -d $tmp/check ]];then
            find "$tmp/check" -name '*.err' -exec tail -c 2048 {} \; >>"$out/failure.log"
        fi
        exit 1
    elif [[ $stage == resident ]];then
        cp "$tmp/sample.csv" "$out/$now.resident.csv"
        awk -F, -v now="$now" '
          NR>1&&$4>1{w[$1]+=$5;c[$1]+=$6;paths=$10;if($12>idle)idle=$12}
          END{print now,"resident",w["resident"]>=w["single"]||c["resident"]>=c["single"]?"slow":"ok",
              paths,idle,w["single"],w["resident"],c["single"],c["resident"]}
        ' "$tmp/sample.csv" >>"$out/status"
    elif [[ $stage == lift ]];then
        cp "$tmp/sample.csv" "$out/$now.lift.csv"
        awk -F, -v now="$now" '
          $2=="warm"{w[$3]+=$5;c[$3]+=$6+$7;paths=$11;joins=$10}
          END{print now,"lift",w["fast"]>=w["ref"]||c["fast"]>=c["ref"]?"slow":"ok",
              paths,joins,w["ref"],w["fast"],c["ref"],c["fast"]}
        ' "$tmp/sample.csv" >>"$out/status"
    else
        local check=$tmp/check
        if [[ -s $check/status ]];then
            awk -v stage="$stage" '{$1=$1" "stage;print}' "$check/status" >>"$out/status"
        else
            record skipped
        fi
        for f in "$check"/*.csv;do
            if [[ -f $f ]];then cp "$f" "$out/$now.$stage.csv";fi
        done
    fi
    discard
    # Keep only compact recent paired timings and a running summary.
    find "$out" -maxdepth 1 -type f -name "[0-9]*.$stage.csv" -printf '%f\n' |
        sort -rn | tail -n +17 | while read -r old;do rm -f -- "$out/$old";done
}
stages=(rank spare lift)
if [[ ${RESIDENT_ONLY:-0} == 1 ]];then
    (( interval>=7200 )) || exit 2
    stages=(resident)
fi
i=0
while (( next+195 < deadline ));do
    now=$(date +%s)
    if ((now<next));then sleep "$((next-now))";fi
    [[ ! -e $out/stop ]] || break
    sample "${stages[i%${#stages[@]}]}"
    ((++i))
    next=$((next+interval))
    now=$(date +%s)
    if ((next<now));then next=$((now+interval));fi
done
