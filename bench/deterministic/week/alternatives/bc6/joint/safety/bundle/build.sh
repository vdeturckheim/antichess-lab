#!/usr/bin/env bash
# Inject each starting board before the first queue pop. Each verifier
# still validates every starting history through its own rules engine.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: build.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=${KD8_DIR:-$week/recovery/strike/nxh3/kd8}
repo=$(realpath "$week/../../..")
mkdir -- "$1"
cd "$1"
bash "$d/../wide/build.sh" base
for v in mail bits;do
    awk -v v="$v" '
        NR==1 {print "#include \"roots.hpp\""}
        v=="mail" && /^    Replay r/ {++start; next}
        v=="mail" && /^    auto start=follow/ {++follow; next}
        v=="mail" && /^    visit\(start.board\);/ {
            print "    for(const auto& key:policyRoots(argv[1])){"
            print "        Replay r{{},{}};"
            print "        visit(follow(key,r).board);"
            print "    }"
            ++enqueue;next
        }
        v=="bits" && /^    Audit a/ {
            print "    deque<Packed> order;"
            print "    BitSet visited;"
            print "    for(const auto& key:policyRoots(argv[1])){"
            ++start
        }
        v=="bits" && /^    auto start=a.start/ {
            print "    auto start=a.start(key);"
            ++follow; next
        }
        v=="bits" && /^    deque<Packed> order/ {++removed;next}
        v=="bits" && /^    BitSet visited;/ {
            print "    if(visited.add(id(start.board))) order.emplace_back(start.board);"
            print "    }"
            ++enqueue; next
        }
        {print}
        END {if(start!=1 || follow!=1 || enqueue!=1 || (v=="bits" && removed!=1))exit 1}
    ' "base/bin/$v.cpp" >"$v.cpp"
    "${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I"$nx" \
        -I"$d" -Ibase/bin -Ibase/src/compact "$v.cpp" -o "$v"
done
