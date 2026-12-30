#!/usr/bin/env bash
# Substitute visited sets and queues only. Each verifier retains its own
# implementation of board identity, rules, prefix replay and move ordering.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: build.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=${KD8_DIR:-$week/recovery/strike/nxh3/kd8}
repo=$(realpath "$week/../../..")
mkdir "$1"
cd "$1"
sed -n '/^struct Packed/,$p' "$d/../flat.inc" >packed.inc
for v in mail bits;do
    awk -v v="$v" '
        NR==1{print "#include <charconv>\n#include <cstdlib>\n#include <cstring>"}
        /^int main/ {
            print "namespace {"
            print "#include \"budget.inc\""
            print "#include \"" v ".inc\""
            if(v=="bits")print "#include \"packed.inc\""
            print "}"
            ++insertions
        }
        v=="mail" {
            if(sub(/queue<Position>/,"queue<MailPacked>"))++queue
            if(sub(/unordered_set<string> seen;/,"MailSet seen;"))++table
            if(/auto id=orbit\(pos\);/){++removed;next}
            if(sub(/seen.insert\(id\).second\)todo.push\(pos\)/,"seen.add(pos))todo.emplace(pos)"))++edge
        }
        v=="bits" {
            if(sub(/deque<Board>/,"deque<Packed>"))++queue
            if(sub(/unordered_set<Key,Hash> visited\{id\(start.board\)\};/,"BitSet visited;visited.add(id(start.board));"))++table
            if(sub(/visited.insert\(id\(next\)\).second/,"visited.add(id(next))"))++edge
        }
        {print}
        END{if(insertions!=1||queue!=1||table!=1||edge!=1||(v=="mail"&&removed!=1))exit 1}
    ' "$nx/$v.cpp" >"$v.cpp"
    "${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I"$nx" -I"$d" "$v.cpp" -o "$v"
done
