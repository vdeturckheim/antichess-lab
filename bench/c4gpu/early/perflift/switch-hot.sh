#!/usr/bin/env bash
set -euo pipefail
umask 077
[[ ! -e STOP48 && ! -e incremental.stop && -s all.tsv && -s latest.tsv && -x inc1 && -x ../../../hot-study/final && ! -e inc1.prehot ]]
[[ $(awk '/MemAvailable/{print $2}' /proc/meminfo) -gt 49000000 ]]
[[ $(df -Pk . |awk 'END{print $4}') -gt 125000000 ]]
if flock -n adaptive.lock true;then echo "inactive";exit 2;fi
if flock -n watch.lock true;then echo "no watch";exit 2;fi
install -m755 ../../../hot-study/final inc1.candidate
echo "requested $(date +%s)"
flag=$(mktemp .hot-stop.XXXXXXXX)
cleanup(){
    if [[ STOP48 -ef $flag ]];then rm -f STOP48;fi
    rm -f "$flag"
}
trap cleanup EXIT
ln "$flag" STOP48
exec 5>adaptive.lock
flock -w 140 5
ln inc1 inc1.prehot
tail -32 incremental.csv >hot.before
wc -l <incremental.csv >hot.line
mv -T inc1.candidate inc1
echo "installed $(date +%s)"
