#!/usr/bin/env bash
# Dedicated working directory with immutable roots, positions.tsv, base.tsv,
# tried.txt and hints.tsv. Work on exact paths. Publish only checked additions.
set -euo pipefail
umask 077
export LC_ALL=C
unset FISH HINTS BOOK PREVIOUS
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
until_epoch=${2:?stop epoch}
lane=${3:-}
batch=${BATCH:-20}
workers=${WORKERS:-4}
slots=${SLOTS:-13000000}
export PASSES=${PASSES:-2}
[[ $until_epoch =~ ^[0-9]+$ ]]
exec 8>planner.lock
flock -n 8
[[ ! -e MIGRATING || -f PREPARED ]]
if [[ ! -e inputs.sha256 ]];then
    sha256sum roots positions.tsv hints.tsv base.tsv tried.txt >inputs.tmp
    mv -T inputs.tmp inputs.sha256
fi
sha256sum --quiet -c inputs.sha256
if [[ -n $lane ]];then
    lane=$(realpath "$lane")
    test -x "$lane/audit"
    test -x "$lane/reach-study/remap"
fi
mkdir -p initial
coproc SESSION { exec "$bin/resident" "$batch"; }
pid=$SESSION_PID
send=${SESSION[1]}
recv=${SESSION[0]}
trap 'kill "$pid" 2>/dev/null || true' EXIT
read -r state <&"$recv"
[[ $state == ready ]]
validate(){
    if [[ -s $1/fresh ]];then
        "$bin/check" <"$1/fresh" >"$1/signs"
        if [[ -n $lane ]];then
            "$lane/audit" <"$1/fresh" >"$1/opened"
            cmp "$1/signs" "$1/opened"
        fi
    fi
}
declare -a waiting=()
every=${STAGE_EVERY:-1}
[[ $every =~ ^[1-9][0-9]*$ ]]
flush(){
    (( ${#waiting[@]} )) || return 0
    local temp step
    temp=$(mktemp -d submit.XXXXXXXX)
    for step in "${waiting[@]}";do cat "$step/fresh";done >"$temp/proofs"
    (cd "$temp";bash "$p/../../../cluster/critical/reuseaudit/rescue.sh" "$lane" "$lane/reach-study/remap" "$lane/audit" d6 proofs --stage)
    rm "$temp/proofs"
    for step in "${waiting[@]}";do touch "$step/SUBMITTED";done
    waiting=()
}
stage(){
    if [[ -n $lane && -s $1/fresh && ! -e $1/SUBMITTED ]];then
        waiting+=("$1")
        if (( ${#waiting[@]} >= every ));then flush;fi
    fi
}
validate initial
stage initial
flush
for ((i=1; ; ++i));do
    target=step.$i
    if [[ -f $target/COMPLETE ]];then
        (cd "$target";sha256sum --quiet -c records.sha256)
        printf 'resume %s\n' "$target" >&"$send"
        read -r state <&"$recv"
        [[ $state == ok ]]
        stage "$target"
        continue
    fi
    [[ ! -e STOP && ( -z $lane || ! -e $lane/STOP48 ) ]] || break
    left=$((until_epoch-$(date +%s)))
    (( left>120 )) || break
    if [[ -n $lane ]];then
        (( $(df -Pk .|awk 'END{print $4}')>125000000 )) || break
        if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)<47000000 ));then
            sleep 8
            i=$((i-1))
            continue
        fi
    fi
    tmp=$(mktemp -d pending.XXXXXXXX)
    printf 'plan %s\n' "$tmp" >&"$send"
    read -r n <&"$recv"
    [[ $n =~ ^[0-9]+$ ]]
    (( n>0 )) || { echo exhausted;break; }
    echo "begin $i $(date +%s) $n"
    timeout -k 5 "$((left-10))" bash "$p/../../solve.sh" "$bin" "$tmp/tasks.txt" "$tmp/search" "$slots" "$workers"
    : >"$tmp/gained"
    action=close
    if [[ -s $tmp/search/proofs.tsv ]];then
        if [[ ${INDEX_GRAFT:-0} == 1 ]];then
            action=attach
        else
            "$bin/graft" "$tmp/search/proofs.tsv" positions.tsv >"$tmp/gained"
        fi
    fi
    printf '%s %s\n' "$action" "$tmp" >&"$send"
    read -r state <&"$recv"
    [[ $state == ok ]]
    validate "$tmp"
    (cd "$tmp";sha256sum tasks.txt fresh status.tsv search/deferred.txt >records.sha256)
    touch "$tmp/COMPLETE"
    mv -T "$tmp" "$target"
    echo "complete $i $(date +%s) $n $(wc -l <"$target/fresh") $(awk '$2!="unknown"{s++}END{print s+0}' "$target/status.tsv")"
    stage "$target"
    if [[ ${STEPS:-0} == "$i" ]];then break;fi
done
flush
exec {send}>&-
wait "$pid"
trap - EXIT
echo "stop $(date +%s)"
