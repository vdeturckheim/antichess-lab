#!/usr/bin/env bash
# Run once in a private focus directory, or repeat until an absolute deadline.
# The normal importers keep ownership of the graph and journal.
set -euo pipefail
umask 077
root=$PWD
scripts=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")
until_epoch=${2:-0}
[[ $until_epoch =~ ^[0-9]+$ && -x $tools/remap && -x $tools/alternates ]]
mkdir -p sweeps
exec 8>sweeps/lock
flock -n 8
attempt(){
    local kind=$1 lane=$root/lane
    if [[ $kind == d6 ]];then lane=$root/d6-48;fi
    local audit=$lane/audit
    if [[ $kind == kd8 ]];then audit=$lane/pull/audit-gains;fi
    [[ -x $lane/stage-incoming && -d $lane/incoming && -x $audit ]]
    cd "$(mktemp -d "$root/sweeps/$kind.XXXXXXXX")"
    echo "pass $(date +%s) $kind ${PWD##*/}"
    # Only dispose of redundant copies in this pass's own scratch space.
    for src in loose inbox ep;do
        [[ $src != inbox || $kind != d6 ]] || continue
        mkdir "$src"
        (
          cd "$src"
          input=$src
          if [[ $src == ep ]];then
              bash "$scripts/scan.sh" "$lane" "$tools/alternates" "$kind"
              [[ -s result/proofs.tsv ]] || exit 0
              input=result/proofs.tsv
          fi
          bash "$scripts/rescue.sh" "$lane" "$tools/remap" "$audit" "$kind" "$input" --stage
          rm -f rescue/aliases result/{matches,proofs}.tsv
        )
    done
}
while (( !until_epoch || $(date +%s)+120 < until_epoch ));do
    [[ ! -e sweeps/stop ]] || exit 0
    for kind in kd8 d6;do
        (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>47000000 )) || continue
        (( $(df -Pk .|awk 'END{print $4}')>115000000 )) || continue
        set +e
        (set -e;attempt "$kind")
        rc=$?
        set -e
        echo "status $kind $rc $(date +%s)"
    done
    ((until_epoch)) || break
    sleep 900
done
