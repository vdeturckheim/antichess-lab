#!/usr/bin/env bash
# No snapshot, search service, SQLite or GPU required.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if (($#));then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
    bin=$tmp
    cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cc[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cc[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
fi
cd "$p/data"
sha256sum -c --strict --quiet SHA256SUMS
gzip -dc final.tsv.gz |"$bin/check" >"$tmp/array"
gzip -dc final.tsv.gz |"$bin/bits" |cmp - "$tmp/array"
awk 'FILENAME==ARGV[1]{r[$1];next}
     NF!=3||($1 in seen)||$2!~/^(-1|1)$/||$3<1{exit 1}
     {seen[$1];ok=0;for(k in r)if(index($1,k)==1)ok=1;if(!ok)exit 1;n+=$3}
     END{print length(seen),n}' "$p/seeds" "$tmp/array" >"$tmp/count"
cmp "$tmp/count" counts
echo "Verified $(cat counts) (histories, nodes)"
