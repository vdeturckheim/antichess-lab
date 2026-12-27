#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
[[ ! -e PAUSE ]] || exit 0
rank=$(cat rank)
[[ $rank =~ ^[0-3]$ ]]
exec 7>protect.lock
flock -n 7 || exit 0
log=$(mktemp .health.XXXXXXXX)
exec >"$log" 2>&1
finish(){
    status=$?
    date -u
    echo "exit $status"
    if ((status));then
        cp "$log" "failure-$(date +%s)"
        logger -t antichess-vault "rank $rank backup failed, see health"
    fi
    mv "$log" health
}
trap finish EXIT
date -u
status=0
timeout 120 bash capture.sh "$rank" || status=1
# Let peers publish before copying. Missing segments are retried next round.
sleep 5
for i in 1 2 3;do
    timeout 180 bash pull.sh "$(((rank+i)%4))" || status=1
done
today=$(date -u +%F)
if [[ ! -e scrubbed || $(cat scrubbed) != "$today" ]];then
    if bash scrub.sh >scrub.tmp;then
        mv scrub.tmp scrub
        echo "$today" >scrubbed
    else
        status=1
    fi
fi
exit "$status"
