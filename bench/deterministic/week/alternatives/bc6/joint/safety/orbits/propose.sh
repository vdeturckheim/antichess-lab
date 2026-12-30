#!/usr/bin/env bash
# Extend the indexed proposer. Keep choices tied to their literal board
# since indices of sorted legal moves change under reflection or rotation.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: propose.sh POLICY_BIN BUNDLE_SEARCH NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=$week/recovery/strike/nxh3
repo=$(realpath "$week/../../..")
p=$(realpath "$1")
b=$(realpath "$2")
mkdir -- "$3"
cd "$3"
awk '
    {if(sub(/1ull<<56/,"1ull<<62"))++n; print}
    END{if(n!=1)exit 1}
' "$b/dense.inc" >dense.inc
for n in 5 6;do
    mkdir "$n"
    awk -v n="$n" '
        /^\/\//{next}
        {if(sub(/popcount\(x.occ\)<=4/,"popcount(x.occ)<=" n))++cap
         if(sub(/uint16_t v\[4\]/,"uint16_t v[" n "]"))++a
         if(sub(/uint16_t arr\[4\]/,"uint16_t arr[" n "]"))++b
         print}
        END{if(cap!=1||a!=1||b!=1)exit 1}
    ' "$nx/kd8/orbit.inc" >"$n/transform.inc"
    awk '
        /^#if defined\(SMALL_ORBITS\)/ {++block;next}
        /^#include "kd8\/orbit.inc"/ {print "#include \"transform.inc\"";++inc;next}
        /^#else/ {++other;next}
        /^#endif/ {++end;next}
        {if(sub(/^Id id\(/,"Id literal("))++fn
         if(sub(/choices\[id\(b\)\]/,"choices[literal(b)]"))++write
         if(sub(/if\(h.seeded\)/,"if(h.seeded \\&\\& choices.contains(literal(b)))"))++check
         if(sub(/choices.at\(id\(b\)\)/,"choices.at(literal(b))"))++get
         print}
        END{if(block!=1||inc!=1||other!=1||end!=1||fn!=1||write!=1||check!=1||get!=1)exit 1}
    ' "$b/bundle.cpp" >"$n/propose.cpp"
    "${CXX:-g++}" -std=c++23 -O3 -I. -I"$repo" -I"$repo/bench/hard-search" \
        -I"$nx" -I"$d/../bundle" -I"$d/../queue" "$n/propose.cpp" \
        "$p/target/release/libleaf_guide.a" -ldl -pthread -o "$n/propose"
done
