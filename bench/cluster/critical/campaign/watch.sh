#!/usr/bin/env bash
# Start in focus/lane. Preserve the current job, then resume its checkpoint.
set -euo pipefail
umask 077
export UNTIL=${1:?end epoch} MAX_KB=42000000 FREE_KB=95000000
export LEAF_SHARDS="$PWD/../../cache27/vault/leaves" LEAF_INDEX="$PWD/../db.bin"
export RESIDENT_SLOTS=1800000000 SCOUT_CHUNK=480 CHUNK=120 CAP=120000000
name=$2
case "$name" in
  lane) export WIDTH=$3 SCOUT=720 ;;
  d6-48) cd ../d6-48; export WIDTH=21 SCOUT=480 ;;
  *) exit 2;;
esac
export WORK="$PWD/trees"
exec 7>watch.lock
flock -n 7
[[ -s seed && -s all.tsv && -s "$LEAF_INDEX" && -x ./rank.native ]]
while (( $(date +%s)<UNTIL ));do
  [[ ! -e STOP48 ]] || break
  if ! flock -n adaptive.lock true;then sleep 30;continue;fi
  if [[ -f trees-joined/todo.tsv && ! -s trees-joined/todo.tsv && -s latest.tsv ]] &&
     awk 'NR==FNR{k[$1]=1;next}$1 in k && $2{delete k[$1]}END{exit length(k)!=0}' seed latest.tsv;then
    echo "seed coverage ready for independent replay";break
  fi
  if (( $(df -Pk . | awk 'END{print $4}')<FREE_KB || $(du -sk trees|cut -f1)>=MAX_KB ));then
    echo "storage guard $(date +%s)";sleep 300;continue
  fi
  echo "resume $name $(date +%s)"
  bash loop48 >>log 2>&1 7>&- &
  pid=$!
  echo "$pid" >next.pid
  status=0; wait "$pid" || status=$?
  echo "exit $status $(date +%s)"
  (( $(date +%s)<UNTIL )) || break
  sleep 60
done
