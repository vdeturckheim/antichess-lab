#!/usr/bin/env bash
# Only the initial queue differs from the one-position safety checkers.
# Each command-line history is followed independently. White owns the policy.
set -euo pipefail
[[ $# == 1 || $# == 2 ]] || { echo 'usage: build.sh NEW_DIRECTORY [POLICY_BIN]' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../../.." && pwd)}
repo=$(cd "$week/../../.."&&pwd)
nx=$week/recovery/strike/nxh3
if [[ $# == 2 ]];then policy=$(realpath "$2");fi
mkdir "$1";cd "$1"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I"$nx" -I"$nx/kd8")
awk '
    /^    expect\(argc/ {print "    expect(argc>=2);"; ++n;next}
    /^    const bool owner=/ {print "    const bool owner=false;";++n;next}
    /^    Replay r/ || /^    auto start=/ {++n;next}
    /^    visit\(start.board/ {
        print "    for(int i=1;i<argc;i++){Replay r{{},{}};visit(follow(argv[i],r).board);}"
        ++n;next
    }
    {print}
    END {if(n!=5)exit 1}
' "$nx/kd8/mail.cpp" >mail.cpp
awk '
    /^    require\(argc/ {print "    require(argc>=2);"; ++n;next}
    /^    const unsigned owner=/ {print "    const unsigned owner=0;";++n;next}
    /^    Audit a/ || /^    auto start=/ || /^    deque<Board> order/ {++n;next}
    /^    unordered_set<Key,Hash> visited/ {
        print "    deque<Board> order; unordered_set<Key,Hash> visited;"
        print "    for(int i=1;i<argc;i++){Audit a{{},{}};auto b=a.start(argv[i]).board;"
        print "        if(visited.insert(id(b)).second)order.push_back(b);}"
        ++n;next
    }
    {print}
    END {if(n!=6)exit 1}
' "$nx/kd8/bits.cpp" >bits.cpp
if [[ $# == 2 ]];then
    awk '
        /^    void run\(Board p/ {print "    void run(vector<Board> roots){";++n;next}
        /^        add\(p\);/ {print "        for(auto p:roots)add(p);";++n;next}
        /^int main\(/ {exit}
        {print}
        END {if(n!=2)exit 1}
    ' "$nx/propose.cpp" >propose.cpp
    cat "$here/main.inc" >>propose.cpp
    "${cc[@]}" -DSMALL_ORBITS propose.cpp "$policy/target/release/libleaf_guide.a" -ldl -pthread -o propose
fi
for v in mail bits;do "${cc[@]}" "$v.cpp" -o "$v";done
