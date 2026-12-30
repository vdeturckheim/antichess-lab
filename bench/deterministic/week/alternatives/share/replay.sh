#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
dest=${EXPORT_TSV:-}
if [[ -n $dest && $dest != /* ]];then dest=$PWD/$dest;fi
if (($#));then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$p/../../../../.." && pwd)}
    bin=$tmp
    cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cc[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cc[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
    "${cc[@]}" "$repo/bench/frontier/expand.cpp" -o "$bin/expand"
fi
(cd "$p/data";sha256sum -c --strict --quiet SHA256SUMS)
cd "$tmp"
gzip -dc "$p/data/checked.tsv.gz" >signed
"$bin/check" <signed >array
"$bin/bits" <signed |cmp - array
cut -f1 array |"$bin/check" --positions |awk '$3!="b"{exit 1}'
sed 's/....$//' <"$p/data/open.keys" |sort -u >parents
"$bin/check" --positions <parents |"$bin/expand" >moves
awk '
    FILENAME=="array" {
        if(NF!=3 || $2!=1 || $3<1 || closed[$1]++)exit 1
        next
    }
    !($1 in closed){print $1}
' array moves |sort |cmp - "$p/data/open.keys"
awk '{
    n+=$3
    if(length($1)==13 || length($1)==29)print
} END{print NR,"Black wins,",n,"replay nodes"}' array
if [[ -n $dest ]];then (set -C; cat signed >"$dest");fi
