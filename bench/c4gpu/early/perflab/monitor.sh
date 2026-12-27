#!/usr/bin/env bash
# Optional bounded regression monitor. Run with nice and taskset on one spare CPU.
# The worker tree is read-only. Only private snapshots are accessed by the selector.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
worker=$(cd "${1:?worker directory}" && pwd)
out=${2:?private output directory}
deadline=${3:?absolute epoch}
interval=${4:-1200}
mkdir -p "$out"
out=$(cd "$out" && pwd)
if [[ $out == "$worker" || $out == "$worker"/* || $interval -lt 300 ]];then exit 2;fi
exec 9>"$out/monitor.lock"
flock -n 9
tmp=$(mktemp -d "$out/.work.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
flags=(-O3 -std=c++20 -ffp-contract=off)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
"${CXX:-g++}" "${flags[@]}" "$p/rank-fast.cpp" -o "$tmp/fast"
"${CXX:-g++}" "${flags[@]}" "$p/../rank.cpp" -o "$tmp/ref"
export REF_BINARY="$tmp/ref" FAST_BINARY="$tmp/fast"
snapshot(){
    local target=$1 turn=$2
    local files=(estimates rank.jitter trees-joined/children.tsv trees-joined/todo.tsv spare-runs/tried)
    (
        cd "$worker"
        stat -c '%i %s %y' "${files[@]}" >"$tmp/before" || exit 1
        mkdir -p "$target/spare-runs" "$target/waves" || exit 1
        cp estimates rank.jitter trees-joined/{children,todo}.tsv "$target/" || exit 1
        cp spare-runs/tried "$target/spare-runs/" || exit 1
        for ((j=(turn%4?turn%4:4);j<turn;j+=4));do
            [[ -d waves/$j/focus ]] || continue
            mkdir -p "$target/waves/$j/focus" || exit 1
            cp waves/"$j"/focus/*.score "$target/waves/$j/focus/" || exit 1
        done
        stat -c '%i %s %y' "${files[@]}" >"$tmp/after" || exit 1
        cmp -s "$tmp/before" "$tmp/after"
    )
}
while (( $(date +%s)+100 < deadline ));do
    now=$(date +%s)
    [[ ! -e "$out/stop" ]] || break
    [[ -f $worker/progress ]] || break
    if (( now - $(stat -c %Y "$worker/progress") > 600 ));then
        echo "$now stale" >>"$out/status"
        break
    fi
    turn=$(find "$worker/waves" -mindepth 1 -maxdepth 1 -type d -printf '%f\n'|grep -E '^[0-9]+$'|sort -n|tail -1)
    dst="$tmp/$now"
    if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) < 28000000 || $(df -Pk "$tmp"|awk 'END{print $4}') < 140000000 ));then
        echo "$now $turn skipped_headroom" >>"$out/status"
    elif snapshot "$dst" "$turn";then
        if timeout 90s bash "$p/compare.sh" "$dst" "$turn" 1 >"$out/$now.csv" 2>"$out/$now.err";then
            awk -F, -v now="$now" -v turn="$turn" '
            NR>1 {ref+=$4;fast+=$5;refcpu+=$6;fastcpu+=$7}
            END {print now,turn,fast>=ref||fastcpu>=refcpu?"slow":"ok",ref,fast,refcpu,fastcpu}
            ' "$out/$now.csv" >>"$out/status"
        else
            echo "$now $turn failed" >>"$out/status"
            exit 1
        fi
    else
        echo "$now $turn changed_input" >>"$out/status"
    fi
    rm -rf "$dst"
    (( now+interval+100 < deadline )) || break
    sleep "$interval"
done
