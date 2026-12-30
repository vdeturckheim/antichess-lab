#!/usr/bin/env bash
# Coordinator. Each peer has the same relative worker path and a private
# relay/vault symlink. Only checkpoint ids and phases cross the shell.
set -euo pipefail
umask 077
export LC_ALL=C
path=$1
until=$2
period=${RELAY_PERIOD:-1800}
[[ $path =~ ^[a-zA-Z0-9_/-]+$ && $until =~ ^[0-9]+$ && $period =~ ^[1-9][0-9]*$ ]]
cd "$HOME/$path"
[[ $(<routes.rank) == 0 ]]
exec 8>relay/leader.lock
flock -n 8
invoke(){
    local i=$1 phase=$2 host
    if (( i==0 ));then
        nice -n12 bash relay/run "$wave" "$phase"
    else
        host=$(awk -v n=$((i+1)) 'NR==n{print $1}' relay/vault/peers)
        [[ $host =~ ^[a-zA-Z0-9.]+$ ]]
        ssh -n -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=5 \
            -o ServerAliveInterval=15 -o ServerAliveCountMax=4 "$host" \
            "cd $path && nice -n12 bash relay/run $wave $phase"
    fi
}
phase(){
    local p=$1 rc=0 i pid
    local -a jobs=()
    for i in {0..3};do
        invoke "$i" "$p" &
        jobs+=("$!")
    done
    for pid in "${jobs[@]}";do wait "$pid" || rc=1;done
    return "$rc"
}
while [[ ! -e relay/STOP ]] && (( $(date +%s)+300 < until ));do
    wave=sync-$(date +%s)
    echo "$wave begin"
    ok=1
    for step in ask mine match install;do
        if ! phase "$step";then echo "$wave deferred $step";ok=0;break;fi
    done
    if ((ok));then echo "$wave done $(date +%s)";fi
    if [[ -n ${ONCE:-} ]];then exit $((1-ok));fi
    sleep "$period"
done
