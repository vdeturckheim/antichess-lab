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
    /wdl_filter::skip\(b,target\)/ {
        sub(/wdl_filter::skip\(b,target\)/, "(wdl_filter::skip(b,target) \\&\\& (!policySeed || wdl_filter::query(b)!=2))")
        ++filters
    }
    /^    auto &entry = lookup\(b\);/ {print "#include \"exit.inc\""; ++hits}
    {print}
    END {if (filters != 1 || hits != 1) exit 1}
' "$shared/profile.inc" >"$out/profile.inc"

# The ordinary guide is reused without its main(). The chosen pilot
# edges are a separate dictionary. They do not set any WDL labels.
awk '
    /^int main\(/ {++end; exit}
    /^Key identify\(const Board& b\)\{/ {print; print "#include \"large.inc\""; ++interner; next}
    /^    GuideMap<bool> marked;/ {print "    GuideMap<unsigned short> marked;"; ++mark; next}
    /^struct Search \{/ {print; print "    GuideMap<Move> prescribed;"; print "#include \"replan.inc\""; print "#include \"graft.inc\""; ++field; next}
    /^            auto& p=plans\[key\];/ {
        print "            if(pathLimit && depth>=pathLimit){defer(key);return;}"
        print "            if (const auto *edge=suggestion(key,b)) {"
        print "                if(closesCycle(b,*edge)){++blocked;defer(key);return;}"
        print "                ++choices;"
        print "                out << uci(*edge) << char(10);"
        print "                write(b.after(*edge), depth+1);"
        print "                marked.at(key)=true;"
        print "                return;"
        print "            }"
        ++inject
    }
    {print}
    END {if (end != 1 || field != 1 || mark != 1 || inject != 1 || interner != 1) exit 1}
' "$guide/guide.cpp" >"$out/guide.inc"
cc=("${CXX:-g++}" -O3 -march=native -std=c++23 -I"$out" -I"$repo" -I"$p"
    -I"$repo/bench/hard-search" -I"$week/bridge" -I"$guide")
lib=("$out/cargo/release/libleaf_guide.a" -ldl -pthread)
"${cc[@]}" -DDFPN_WDL "$p/pilot.cpp" "${lib[@]}" -o "$out/pilot"
"${cc[@]}" -DDFPN_WDL -DPILOT_POLICY "$p/pilot.cpp" "${lib[@]}" -o "$out/policy-seed"
"${cc[@]}" "$p/finish.cpp" "${lib[@]}" -o "$out/finish"
"${cc[@]}" -DPILOT_PACKED "$p/finish.cpp" "${lib[@]}" -o "$out/finish-small"
for tool in risk splice; do
    "${cc[@]}" -DPILOT_PACKED "$p/$tool.cpp" "${lib[@]}" -o "$out/$tool"
done

mkdir -p "$out/black"
"${cc[@]}" "$week/bridge/verify.cpp" -o "$out/black/verify"
"${cc[@]}" "$week/bridge/verifybits.cpp" -o "$out/black/verifybits"
