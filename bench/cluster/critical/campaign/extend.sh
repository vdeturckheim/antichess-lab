#!/usr/bin/env bash
# Run in focus/lane with the same RDMA environment as the current workers.
set -euo pipefail
umask 077
rank=$1
start=$2
end=$3
: "${HOSTS:?private RDMA endpoints required}"
export LEAF_SHARDS="$PWD/../../cache27/vault/leaves" LEAF_INDEX="$PWD/../db.bin"
exec 6>extension.lock
flock -n 6
while (( $(date +%s)<start ));do
  [[ ! -e STOP48 ]] || exit 0
  sleep 15
done
(( $(date +%s)<end )) || exit 0
(cd share2 && exec bash share.sh "$rank" "$((start+30))" "$end" >>log 2>&1) &
(cd pull && exec bash pull.sh "$rank" "$((start+215))" "$end" >>log 2>&1) &
wait
