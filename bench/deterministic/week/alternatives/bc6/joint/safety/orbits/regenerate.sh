#!/usr/bin/env bash
# Optional search reproduction. Full independent replay is in test.sh.
set -euo pipefail
export LC_ALL=C WDL_PIECES=5
[[ $# == 3 ]] || { echo 'usage: regenerate.sh BUNDLE_SEARCH ORBIT_SEARCH NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?set WDL to local antichess tables}"
d=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
tools=$(realpath "$2")
mkdir -- "$3"
cd "$3"
for case in pair six;do
    f=$d/$case
    side=()
    mkdir "$case"
    for i in 1 2;do
        if [[ $case == six ]];then
            side=(black)
            root=$(sed -n "${i}p" "$f/roots")
            zstd -qdc "$f/hints.zst" | grep "^$root" >"$case/$i"
        else
            : >"$case/$i"
        fi
    done
    for n in 4 5 6;do
        bin=$tools/$n
        ref=$f/five.bin
        if [[ $n == 4 ]];then
            bin=$base
            ref=$f/four.bin
        elif [[ $case == six && $n == 6 ]];then
            ref=$f/six.bin
        fi
        "$bin/propose" "$f/roots" "$case" 120000 8 /dev/null "${side[@]}" >"$case-$n.bin" 2>"$case-$n.log"
        cmp "$case-$n.bin" "$ref"
    done
done
