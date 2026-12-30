#!/usr/bin/env bash
# Patch disposable build products only. The ordinary solver is the control.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: build.sh WEEK_TOOLS NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir "$2"
cd "$2"
awk -v srcfile="$d/prior.inc" '
    {print}
    /^struct Compact \{/ {
        while ((getline line < srcfile) > 0) print line
        close(srcfile)
        ++added
    }
    /^  bool repeats\(const Board &b, U d\)/ {
        print "    if (d && earlier(b)) return true;"
        ++called
    }
    END { if (added!=1 || called!=1) exit 1 }
' "$w/jobs/profile.inc" >profile.inc
awk '
    /^    search.visit\(1, Board\(root.board\),/ {
        print "    search.remember(history.path, Board(root.board));"
        ++called
    }
    {print}
    END {if (called!=1) exit 1}
' "$week/shortcut/split.cpp" >split.cpp
flags=(-std=c++23 -O3 -I"$PWD" -I"$repo" -I"$repo/bench/hard-search")
g++ "${flags[@]}" split.cpp -o split
g++ "${flags[@]}" "$d/test.cpp" -o test
