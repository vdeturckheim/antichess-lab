#!/usr/bin/env bash
# Separate binary, identical shared DFPN driver and ordering. Require all patch
# points so a changed search cannot silently run the old algorithm.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$p/../../.." && pwd)
repo=${REPO_ROOT:-$(cd "$week/../../.." && pwd)}
(($#==2)) || { echo "usage: build.sh BIN NEW_DIR" >&2; exit 2; }
bin=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
REPO_ROOT="$repo" bash "$week/alternatives/d5/build.sh" "$bin/jobs" "$out/base"
if [[ -n ${GUIDE_LIB:-} ]];then GUIDE_LIB=$(realpath "$GUIDE_LIB"); fi
cd "$out"
awk '
/const bool share =/ {
    print "  U quiet[257]{};"
    print "  const U quietLimit = std::getenv(\"QUIET\") ? std::stoul(std::getenv(\"QUIET\")) : 16;"
    a++
}
/const bool reset =/ {sub("const bool reset","const bool zero"); b++}
/Bound repeated visits/ {
    print "    quiet[depth] = (depth && !zero) ? quiet[depth-1] + 1 : 0;"
    print "    const bool reset=share && cutoff && depth && quiet[depth]<=quietLimit;"
    print "    U stamp=quiet[depth]*2u;"
    c++
}
/entry.generation>=2/ {
    sub("entry.generation>=2","entry.generation>=2 \\&\\& (entry.generation-2)/2==quiet[depth]")
    d++
}
/entry.generation==3/ {sub("entry.generation==3","entry.generation==stamp+3"); e++}
/entry.generation=3;/ {sub("entry.generation=3;","entry.generation=stamp+3;"); f++}
/entry=\{b,id,n.next/ {
    g+=sub(/n.next==~0u\?3u:2u/,"stamp+(n.next==~0u?3u:2u)")
}
{print}
END{if(a!=1||b!=1||c!=1||d!=1||e!=1||f!=1||g!=1)exit 1}
' base/profile.inc >profile.inc
cp base/shared.cpp .
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$repo/bench/hard-search" -I. shared.cpp -o split
if [[ -n ${GUIDE_LIB:-} ]]; then
    "${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -march=native -DDFPN_WDL \
        -I"$week/bridge" -I"$repo" -I"$repo/bench/hard-search" -I. \
        shared.cpp "$GUIDE_LIB" -ldl -pthread -o wsplit
fi
