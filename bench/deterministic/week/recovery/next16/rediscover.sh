#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: rediscover.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
base=xc2c4b8c6d1b3b7b5
q=${base}b3b5
n=${q}c6b4b5d7b4a2
search(){
    local id=$1 key=$2
    shift 2
    "$w/jobs/split" "$key" black "$@" "$id.gaps" >"$id.win" 2>"$id.log"
}
search 1 "${base}c4b5" 1750000 14 6 2
search 2 "${q}c6b4b5b4" 1100000 16 4 2
search 3 "$q" 56900000 13 10 5
search 4 "$n" 12400000 13 10 3
search 5 "${n}d7c7d8c7a1a2" 35100000 14 6 4
cat {1,2,3}.win >queen
cat {1,2,4,5}.win >knight
cat {1..5}.log >timings.csv
zstd -qdc "$d/pin13.zst" | cmp - queen
zstd -qdc "$d/knight.zst" | cmp - knight
bash "$d/replay.sh" "$w" checked
