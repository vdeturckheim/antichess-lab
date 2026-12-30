#!/usr/bin/env bash
# A warm shared arena may outlive the on-disk executable after a rebuild.
# Require the actual resident process, allocation, lock file and listener.
resident_process(){
    local d=$1 pid=$2 mb=$3 mem=$4 floor=$5 exe fd target listener lock=0 open=0
    [[ $pid =~ ^[0-9]+$ && $mb =~ ^[0-9]+$ && $mem =~ ^[0-9]+$ && $floor =~ ^[0-9]+$ ]] || return 1
    ((mb>=41000 && mem>=floor+4000000)) || return 1
    [[ -S $d/.frontier/socket && -f $d/.frontier/owner ]] || return 1
    exe=$(readlink "/proc/$pid/exe") || return 1
    [[ $exe == "$d/server" || $exe == "$d/server (deleted)" ]] || return 1
    # The server binds a relative path. Check the socket inode in its
    # descriptor table, since other workers can bind the same relative name.
    listener=$(awk '$4=="00010000" && $5=="0005" && $6=="01" && $8==".frontier/socket" {print $7}' /proc/net/unix) || return 1
    [[ -n $listener ]] || return 1
    for fd in /proc/"$pid"/fd/*;do
        if [[ $fd -ef $d/.frontier/owner ]];then lock=1;fi
        target=$(readlink "$fd") || continue
        if [[ $target =~ ^socket:\[([0-9]+)\]$ ]] && grep -Fxq "${BASH_REMATCH[1]}" <<<"$listener";then open=1;fi
    done
    ((lock && open)) || return 1
    # Refuse an orphan with an unlocked file or a failing flock command.
    local rc=0
    flock -n -E 77 "$d/.frontier/owner" true || rc=$?
    [[ $rc == 77 && $(readlink "/proc/$pid/exe") == "$exe" ]]
}
warm_arena(){
    local d=$1 mem=$2 floor=$3 pid mb
    while read -r pid mb;do
        resident_process "$d" "$pid" "$mb" "$mem" "$floor" && return 0
    done < <(nvidia-smi --query-compute-apps=pid,used_memory --format=csv,noheader,nounits |tr -d ,)
    return 1
}
arena_safe(){
    local mem
    mem=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
    ((mem>=MIN_RAM_KB+48500000)) || warm_arena "$owner" "$mem" "$MIN_RAM_KB"
}
