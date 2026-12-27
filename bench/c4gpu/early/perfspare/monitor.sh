#!/usr/bin/env bash
# Low-priority, single-core monitoring. Launch via nice -n 15 taskset -c <core>.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
src=$(cd "${1:?worker}" && pwd)
out=$(realpath -m "${2:?output directory}")
end=${3:?absolute epoch}
interval=${4:-1800}
[[ $out != "$src" && $out != "$src"/* && $interval -ge 600 ]] || exit 2
mkdir -p "$out"
exec 9>"$out/monitor.lock"
flock -n 9
tmp=$(mktemp -d "$out/.sample.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
snapshot(){
    (
        cd "$src" || exit 1
        files=(trees-joined/todo.tsv latest.tsv estimates spare-runs/tried)
        stat -c '%i %s %y' "${files[@]}" >"$tmp/before" || exit 1
        cp "${files[@]}" "$tmp/" || exit 1
        stat -c '%i %s %y' "${files[@]}" >"$tmp/after" || exit 1
        cmp -s "$tmp/before" "$tmp/after"
    )
}
while (( $(date +%s)+120 < end ));do
    now=$(date +%s)
    [[ -f "$src/progress" && ! -e "$out/stop" ]] || break
    if (( now - $(stat -c %Y "$src/progress") > 600 ));then
        echo "$now stale" >>"$out/status"
        break
    fi
    if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) < 42000000 ||
          $(df -Pk "$tmp"|awk 'END{print $4}') < 140000000 ));then
        echo "$now skipped_headroom" >>"$out/status"
    elif snapshot;then
        if timeout 100s bash "$p/compare.sh" "$tmp" 1 >"$out/$now.csv" 2>"$out/$now.err";then
            awk -F, -v now="$now" '
              NR>1 {r[$2]+=$5;f[$2]+=$6;rc[$2]+=$7;fc[$2]+=$8}
              END {for(s in r)print now,s,f[s]>=r[s]||fc[s]>=rc[s]?"slow":"ok",r[s],f[s],rc[s],fc[s]}
            ' "$out/$now.csv" >>"$out/status"
        else
            echo "$now failed" >>"$out/status"
            exit 1
        fi
    else
        echo "$now changed_input" >>"$out/status"
    fi
    rm -f "$tmp"/{todo.tsv,latest.tsv,estimates,tried}
    (( now+interval+120 < end )) || break
    sleep "$interval"
done
