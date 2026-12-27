#!/usr/bin/env bash
# Sample a GB10 worker without changing its scheduling policy.
# Columns ending in _kib report KiB. PSI and paging are cumulative deltas.
set -euo pipefail
export LC_ALL=C
worker=$(realpath "${1:?worker directory}")
seconds=${2:-600}
[[ $seconds =~ ^[1-9][0-9]*$ && $seconds -le 1800 ]] || exit 2
begin=$(date +%s)
echo 'sample,elapsed_s,wave,stage,lift_kib,search_kib,selector_kib,available_kib,swap_used_kib,swap_in_pages,swap_out_pages,oom_events,psi_some_us,psi_full_us'
i=0
while (( $(date +%s)-begin < seconds ));do
    lift=0 search=0 selector=0
    while read -r pid cmd rss;do
        [[ $(readlink "/proc/$pid/cwd" 2>/dev/null || true) == "$worker" ]] || continue
        case "$cmd" in
            lift.base) lift=$((lift+rss));;
            search|search.cuda) search=$((search+rss));;
            *) selector=$((selector+rss));;
        esac
    done < <(ps -C search,search.cuda,lift.base,spare.fast,rank.fast -o pid=,comm=,rss=)
    wave=$(tail -90 "$worker/progress" | awk '$2 ~ /^waves\/[0-9]+\//{split($2,a,"/");n=a[2];s=a[3]}END{print n+0","(s=="focus"?"focus":"scout")}')
    if ((lift>0));then stage=lift
    elif ((search>0));then stage=${wave#*,}
    elif ((selector>0));then stage=selection
    else stage=other;fi
    read -r avail swap sin sout oom some full < <(awk '
        /^MemAvailable:/{m=$2}
        /^SwapTotal:/{t=$2}
        /^SwapFree:/{f=$2}
        /^pswpin /{a=$2}
        /^pswpout /{b=$2}
        /^oom_kill /{o=$2}
        /^some /{split($NF,x,"=");s=x[2]}
        /^full /{split($NF,x,"=");u=x[2]}
        END{print m,t-f,a,b,o,s,u}' /proc/meminfo /proc/vmstat /proc/pressure/memory)
    if ((i==0));then i0=$sin o0=$sout kill0=$oom s0=$some f0=$full;fi
    echo "$i,$(($(date +%s)-begin)),${wave%,*},$stage,$lift,$search,$selector,$avail,$swap,$((sin-i0)),$((sout-o0)),$((oom-kill0)),$((some-s0)),$((full-f0))"
    ((++i))
    sleep 1
done
