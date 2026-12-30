#!/usr/bin/env bash
# Compile both checkers from the generated shared-policy sources. Only the
# symmetry threshold and the corresponding mailbox scratch arrays change.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: build.sh BUNDLE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=${KD8_DIR:-$week/recovery/strike/nxh3/kd8}
repo=$(realpath "$week/../../..")
b=$(realpath "$1")
mkdir -- "$2"
cd "$2"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I"$nx" -I"$nx/.." -I"$d/../bundle" -I"$b/base/bin" -I"$b/base/src/compact")
for n in 5 6;do
    mkdir "$n"
    awk -v n="$n" '
        { if(sub(/int squares\[4\]/,"int squares[" n "]"))++a
          if(sub(/n==4\|\|p.ep/,"n==" n "||p.ep"))++b
          if(sub(/unsigned code\[4\]/,"unsigned code[" n "]"))++c
          print }
        END{if(a!=1||b!=1||c!=1)exit 1}
    ' "$b/mail.cpp" >"$n/mail.cpp"
    awk -v n="$n" '
        { if(sub(/popcount\(key.locations\)>4\|\|b.ep/,"popcount(key.locations)>" n "||b.ep"))++a
          print }
        END{if(a!=1)exit 1}
    ' "$b/bits.cpp" >"$n/bits.cpp"
    for v in bits mail;do
        "${cc[@]}" "$n/$v.cpp" -o "$n/$v"
    done
done
"${cc[@]}" "$d/recode.cpp" -o recode
