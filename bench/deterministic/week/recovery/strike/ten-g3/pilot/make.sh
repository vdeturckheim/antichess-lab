#!/usr/bin/env bash
# Extract the local pilot variants into the build directory only.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$p/../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
out=$(realpath "$1")
guide="$week/recovery/forcing/guide"
shared="$out/white/shared"
cp "$shared/shared.cpp" "$out/"
awk '
    /^    auto &entry = lookup\(b\);/ {print "#include \"exit.inc\""; ++hits}
    {print}
    END {if (hits != 1) exit 1}
' "$shared/profile.inc" >"$out/profile.inc"

# The ordinary guide is reused without its main(). The chosen pilot
# edges are a separate dictionary. They do not set any WDL labels.
awk '
    /^int main\(/ {++end; exit}
    /^struct Search \{/ {print; print "    unordered_map<Key,Move,Hash> prescribed;"; ++field; next}
    /^            auto& p=plans\[key\];/ {
        print "            if (auto edge=prescribed.find(key); edge!=prescribed.end()) {"
        print "                ++choices;"
        print "                out << uci(edge->second) << char(10);"
        print "                write(b.after(edge->second), depth+1);"
        print "                marked.at(key)=true;"
        print "                return;"
        print "            }"
        ++inject
    }
    {print}
    END {if (end != 1 || field != 1 || inject != 1) exit 1}
' "$guide/guide.cpp" >"$out/guide.inc"
cc=("${CXX:-g++}" -O3 -march=native -std=c++23 -I"$out" -I"$repo" -I"$p"
    -I"$repo/bench/hard-search" -I"$week/bridge" -I"$guide")
lib=("$out/cargo/release/libleaf_guide.a" -ldl -pthread)
"${cc[@]}" -DDFPN_WDL "$p/pilot.cpp" "${lib[@]}" -o "$out/pilot"
"${cc[@]}" "$p/finish.cpp" "${lib[@]}" -o "$out/finish"
