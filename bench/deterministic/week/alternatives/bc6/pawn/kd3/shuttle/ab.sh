#!/usr/bin/env bash
# Compare the stock frontier with a temporary build with the shuttle cutoff.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: WDL=... ab.sh PILOT_BUILD NEW_DIR' >&2; exit 2; }
: "${WDL:?set WDL}"
here=$(cd "$(dirname "$0")" && pwd)
base=$(cd "$here/.." && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
p=$week/recovery/strike/ten-g3/pilot
bin=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$base/build.sh" "$bin" plain
mkdir instrumented
sed '/^int main(/,$d' "$p/pilot.cpp" >instrumented/extract.inc
cp "$bin/shared.cpp" instrumented/
sed -e '1i#include "shuttle.hpp"\nstatic unsigned long long cuts=0;' \
    -e 's/filterBishops \&\& strandedBishop(b)/filterBishops \&\& (strandedBishop(b) || (shuttle::denied(b,target) \&\& ++cuts))/' \
    "$bin/profile.inc" >instrumented/profile.inc
grep -q '++cuts' instrumented/profile.inc
sed 's/<< splitter.pending/<< splitter.pending << char(9) << cuts/' \
    "$base/frontier.cpp" >instrumented/frontier.cpp
grep -q '<< cuts' instrumented/frontier.cpp
g++ -O3 -march=native -std=c++23 -Iinstrumented -I"$here" -I"$bin" \
  -I"$repo" -I"$p" -I"$repo/bench/hard-search" -I"$week/bridge" \
  -I"$week/recovery/forcing/guide" -DDFPN_WDL instrumented/frontier.cpp \
  "$bin/cargo/release/libleaf_guide.a" -ldl -pthread -o filtered
export PILOT_SIDE=black PILOT_PRUNE=3
printf 'input\tmode\tpn\tdn\texpanded\tused\treused\tprobes\tlabels\tkept\tpending\tcuts\tseconds\tpeak_KiB\n'
n=0
while read -r key; do
    ((++n))
    step=0
    for mode in plain filtered filtered plain; do
        ((++step))
        x=$n.$step
        /usr/bin/time -o "$x.time" -f '%e\t%M' "./$mode" "$key" 3 2000000 14 4 2 "$x.gaps" >"$x.plan" 2>"$x.log"
        fields=$(cat "$x.log")
        if [[ $mode == plain ]]; then fields+=$'\t0';fi
        printf '%s\t%s\t%s\t%s\n' "$n" "$mode" "$fields" "$(cat "$x.time")"
    done
done <"$here/inputs"
