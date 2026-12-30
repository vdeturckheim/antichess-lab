#!/usr/bin/env bash
# Reversible positions can carry assumptions about the current ancestor
# chain. Keep such positions local until the enclosing cycle is complete.
# Only this proposal executable changes. Its output has no proof status.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: build.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
src=$week/recovery/strike/ten-g3/pilot
pilot=$(realpath "$1")
mkdir "$2";cd "$2"
WEEK_DIR=$week bash "$here/../../king/cycles.sh" "$pilot" baseline
cp baseline/shared.cpp baseline/policy.cpp .
# Each obligation attaches at the corresponding repeated ancestor.
# For a chosen owner move, carry the chosen child's remaining distance.
# At an opponent node all children must fit, so take their maximum.
# A reset cannot point to an earlier ancestor with the old material.
awk '
    /uint16_t move, pending;/ {
        print
        print "  uint16_t need=0;"
        ++field
        next
    }
    /static_assert\(sizeof\(Slot\)/ {++size;next}
    /n.pn = U\(b.turn\)==target / {
        print "          n.need=depth-i;"
        ++repeat
    }
    /if \(tree\[j\].excluded\(\)\) \{/ {
        print "          if(tree[j].need > n.need+1)n.need=tree[j].need-1;"
        ++carry
    }
    /tree\[entry.id\].solved\(\) && !tree\[entry.id\].excluded\(\)/ {
        sub(/!tree\[entry.id\].excluded/,"!tree[entry.id].need \\&\\& !tree[entry.id].excluded")
        ++probe
    }
    /if \(!n.excluded\(\)\)/ {
        sub(/!n.excluded\(\)/,"!n.excluded() \\&\\& !n.need")
        ++store
    }
    {print}
    END {if(field!=1||size!=1||repeat!=1||carry!=1||probe!=1||store!=1)exit 1}
' baseline/profile.inc >profile.inc
"${CXX:-g++}" -O3 -std=c++23 -march=native -DPILOT_POLICY -DDFPN_WDL \
    -I"$PWD" -I"$pilot" -I"$repo" -I"$src" -I"$repo/bench/hard-search" \
    -I"$week/bridge" -I"$week/recovery/forcing/guide" policy.cpp \
    "$pilot/cargo/release/libleaf_guide.a" -ldl -pthread -o guarded
