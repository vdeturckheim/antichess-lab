#!/usr/bin/env bash
# Read-only, host-free progress from the last published local checkpoints.
set -euo pipefail
export LC_ALL=C
at=$(date +%s)
end=$(awk '$1=="start"{v=$4} END{print v}' "${1:-weekly.log}")
[[ $end =~ ^[1-9][0-9]*$ ]]
snapshot=$(realpath census/latest)
assigned=$(realpath current)
(cd "$snapshot";sha256sum --strict --quiet -c SHA256SUMS)
(cd "$assigned";sha256sum --strict --quiet -c SHA256SUMS)
read -r scan excluded wins pending unresolved <"$snapshot/counts"
arms=$(awk '$2=="black"{n++}END{if(NR!=22)exit 1;print n+0}' "$snapshot/coverage.tsv")
printf 'observed_utc\t%d\nscan_age_s\t%d\nremaining_s\t%d\n' "$at" "$((at-scan))" "$((end>at?end-at:0))"
printf 'black_arms\t%d\nunknown_arms\t%d\n' "$arms" "$unresolved"
printf 'replies_white\t%d\nreplies_black\t%d\nreplies_unknown\t%d\n' "$excluded" "$wins" "$pending"
printf 'unknown_fourth_moves\t%d\n' "$(wc -l <"$snapshot/gates.tsv")"
if [[ -s routes.rank && -d routes.current ]];then
    sched=$(realpath routes.current)
    (cd "$sched";sha256sum --strict --quiet -c SHA256SUMS)
    awk '{print "strategy\t"$1"\t"$3"\t"$6"\t"$7}' "$sched/routes.tsv"
fi
if [[ -f "$snapshot/SOLVED" ]];then
    echo 'Full certificate available for independent replay'
elif [[ -f "$snapshot/REFUTED" ]];then
    echo 'This defense fails against a proven White third move'
else
    echo '1.c4 unresolved'
fi
awk -v now="$at" -v end="$end" -v left="$unresolved" '
    END{if(left && end>now)printf "required_mean_hours_per_missing_arm\t%.3f\n",(end-now)/(3600*left)}' /dev/null
if [[ -s policy.tsv ]];then
    awk 'END{print "latest_wave\t"$2"\nphase\t"$4"\nseconds_since_local_gain_at_dispatch\t"$3}' policy.tsv
fi
awk '{print "owned\t"$0}' "$assigned/roots.tsv"
