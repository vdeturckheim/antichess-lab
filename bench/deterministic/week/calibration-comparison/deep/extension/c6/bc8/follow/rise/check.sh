#!/usr/bin/env bash
# Same rules and literal queues as the two forest verifiers. Compact
# visited sets for endgames and exact dictionary keys in larger positions.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: check.sh FOREST_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
base=${COMPACT_DIR:-$week/alternatives/bc6/joint/safety/compact}
nx=$week/recovery/strike/nxh3
src=$(realpath "$1")
mkdir "$2";cd "$2"
awk '
    /vector<Wide> slots;/ {print "    unordered_set<string> large;";++n}
    /size_t size\(\)const/ {sub(/return filled;/,"return filled+large.size();");++n}
    /const auto literal=MailPacked/ {
        print "        if(count_if(begin(p.squares),end(p.squares),[](auto x){return x!=0;})>8){"
        print "            auto inserted=large.insert(orbit(p)).second;"
        print "            expect(size()<=cap);return inserted;"
        print "        }"
        ++n
    }
    {sub(/expect\(filled<cap\);/,"expect(size()<cap);");print}
    END{if(n!=3)exit 1}
' "$base/mail.inc" >mail.inc
# The bitboard verifier already has an exact ID for larger positions.
# Its full ID uses the entire occupancy and an interned board record.
sed 's/require(k.locations\&\&popcount(k.locations)<=8);/require(k.locations);/' "$base/bits.inc" >bits.inc
for v in mail bits;do
    awk -v v="$v" '
        NR==1 {print "#include <charconv>\n#include <cstdlib>\n#include <cstring>"}
        /^int main/ {
            print "namespace {"
            print "#include \"budget.inc\""
            print "#include \"" v ".inc\""
            print "}"
            ++insert
        }
        v=="mail" {
            if(sub(/unordered_set<string> seen;/,"MailSet seen;"))++table
            if(/auto id=orbit\(pos\);/){++removed;next}
            if(sub(/seen.insert\(id\).second/,"seen.add(pos)"))++edge
        }
        v=="bits" {
            if(sub(/unordered_set<Key,Hash> visited;/,"BitSet visited;"))++table
            if(sub(/visited.insert\(id\(b\)\).second/,"visited.add(id(b))"))++start
            if(sub(/visited.insert\(id\(next\)\).second/,"visited.add(id(next))"))++edge
        }
        {print}
        END{if(insert!=1||table!=1||edge!=1||(v=="mail" ? removed : start)!=1)exit 1}
    ' "$src/$v.cpp" >"$v.cpp"
    "${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I"$nx" -I"$nx/kd8" -I"$base" "$v.cpp" -o "$v"
done
