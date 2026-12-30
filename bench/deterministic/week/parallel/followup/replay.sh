#!/usr/bin/env bash
# Check every history from the initial board. No proof pool or search needed.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if (($#));then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$p/../../../../.." && pwd)}
    bin=$tmp
    cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cc[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cc[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
fi
cd "$p"
sha256sum -c --strict --quiet SHA256SUMS
for x in proofs donors;do
    gzip -dc "$x.tsv.gz" |"$bin/check" >"$tmp/$x"
    gzip -dc "$x.tsv.gz" |"$bin/bits" |cmp - "$tmp/$x"
done
cut -f1-3 results.tsv |cmp - "$tmp/proofs"
awk 'NF!=4||$2!=1{exit 1}{rows[$4]++;total+=$3}
     END{if(rows["refutation"]!=5||rows["transfer"]!=13||rows["prior"]!=13||rows["scout"]!=11)exit 1
         print NR,"histories", total,"nodes"}' results.tsv
