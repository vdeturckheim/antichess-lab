#!/usr/bin/env bash
# Authenticate the full files even though only four buckets are read.
set -euo pipefail
export dir=${1:?4v1 archive directory}
awk '$2~/^[NBRQK]{4}v[NBRQK]\.i16$/{print $1,$2}' bench/five/results/tables.sha256 |
  xargs -n2 -P "${JOBS:-4}" bash -ec '
    set -o pipefail
    zstd -dc "$dir/$2.zst" | sha256sum -c --status <(printf "%s  -\n" "$1")
    echo "$2"' _ | LC_ALL=C sort | awk '{print}END{if(NR!=350)exit 1}'
