#!/usr/bin/env bash
# Optional low-priority differential sampler. The worker is read-only.
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=1
p=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "${1:?worker directory}")
out=$(realpath -m "${2:?private output directory}")
end=${3:?absolute stop epoch}
next=${4:-$(date +%s)}
interval=${5:-1200}
[[ $out != "$src" && $out != "$src"/* && $interval -ge 600 ]] || exit 2
mkdir -p "$out"
exec 9>"$out/monitor.lock"
flock -n 9
while (( next+200 < end ));do
    now=$(date +%s)
    (( now+200 < end )) || break
    if (( now<next ));then sleep "$((next-now))";fi
    now=$(date +%s)
    [[ ! -f $out/stop && -f $src/progress ]] || break
    (( now+200 < end )) || break
    if (( now - $(stat -c %Y "$src/progress") > 600 ));then
        echo "$now stale" >>"$out/status"
        break
    fi
    if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) < 52000000 ||
          $(df -Pk "$out"|awk 'END{print $4}') < 150000000 ));then
        echo "$now skipped_headroom" >>"$out/status"
    else
        scratch=$(mktemp -d "$out/.snapshot.XXXXXX")
        rc=0
        TMPDIR="$scratch" timeout -k 5 185 bash "$p/compare.sh" "$src" 1 \
            >"$out/$now.csv" 2>"$out/$now.log" || rc=$?
        rm -rf "$scratch"
        case "$rc" in
        0) awk -F, -v now="$now" '
            $2=="warm" {w[$3]+=$5;c[$3]+=$6+$7;paths=$11;joins=$10}
            END {print now,paths,joins,w["fast"]>=w["ref"]||c["fast"]>=c["ref"]?"slow":"ok",
                       w["ref"],w["fast"],c["ref"],c["fast"]}
          ' "$out/$now.csv" >>"$out/status";;
        75) echo "$now changed_input" >>"$out/status";;
        124) echo "$now timeout" >>"$out/status";;
        *) echo "$now failed $rc" >>"$out/status";exit 1;;
        esac
    fi
    next=$((now+interval))
done
