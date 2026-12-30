#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: build.sh PILOT_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_SOURCE:-$(realpath "$d/../../../../../../../..")}
repo=$(realpath "$week/../../..")
p=$week/recovery/strike/ten-g3/pilot
pilot=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
cp "$pilot/shared.cpp" "$out/"
# Apply the same rule at first expansion and on every reconstruction of
# the implicit sibling list. Keep the original pilot sources untouched.
awk '
    /^  void visit\(U id/ {invisit=1}
    /^  std::vector<Node> proof/ {invisit=0}
    {print}
    invisit && /expand\(b, tables, list\);/ {
        print "#include \"select.inc\""; ++count
    }
    END { if(count!=2) exit 1 }
' "$pilot/profile.inc" >"$out/profile.inc"
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$out" -I"$d" -I"$pilot" \
    -I"$repo" -I"$p" -I"$repo/bench/hard-search" -I"$week/bridge" \
    -I"$week/recovery/forcing/guide" -DDFPN_WDL "$p/pilot.cpp" \
    "$pilot/cargo/release/libleaf_guide.a" -ldl -pthread -o "$out/pilot"
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$pilot" \
    -I"$repo" -I"$p" -I"$repo/bench/hard-search" -I"$week/bridge" \
    -I"$week/recovery/forcing/guide" "$d/forest.cpp" \
    "$pilot/cargo/release/libleaf_guide.a" -ldl -pthread -o "$out/forest"
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$week" -I"$repo" -I"$p" \
    "$d/merge.cpp" -o "$out/merge"
