#!/usr/bin/env bash
# Use a private, quiescent snapshot, never a worker directory.
set -euo pipefail
export LC_ALL=C TMPDIR=/dev/shm
d=$(cd "$(dirname "$0")" && pwd)
cd "$1"
[[ ! -e adaptive.lock ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
turn=$2
comp=$(cat shared.owner)
echo owner,turn,set,method,elapsed,user,system,peak_kib
order="baseline fused"
if [[ $3 == reverse ]];then order="fused baseline";fi
for stage in scout deep;do
    if [[ $stage == scout ]];then src=./children.tsv;rows=720;else src=./todo.tsv;rows=120;fi
    for arm in $order;do
        file=rank.original
        [[ $arm == baseline ]] || file="$d/rank.sh"
        /usr/bin/time -o "$tmp/time" -f "$comp,$turn,$stage,$arm,%e,%U,%S,%M" \
            nice -n 15 bash "$file" 49 "$turn" "$rows" estimates "$src" rank.jitter >"$tmp/$arm"
        cat "$tmp/time"
    done
    cmp "$tmp/baseline" "$tmp/fused"
done
