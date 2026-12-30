#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: test.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=${KD8_DIR:-$week/recovery/strike/nxh3/kd8}
repo=$(realpath "$week/../../..")
bash "$d/build.sh" "$1"
cd "$1"
export POLICY_STATES=1000
bash "$nx/test-endpoint.sh" bin
# Tail of the compact regression with one fewer capture in the first case.
first=xc2c4b8c6g2g4b7b5c4b5g8f6b5c6f6g4c6d7g4h2h1h2e8d7h2h7h8h7d1a4d7e6a4a7a8a7a2a3a7a3b1a3d8d2c1d2h7h3f1h3e6d5h3c8f7f5c8f5g7g6f5g6
second=${first}f8h6d2h6
printf '\015\002\002\001' >thirteen
printf '\002\002\001' >twelve
printf '\002\002' >short
printf '\002\002\001\000' >extra
printf '\377\002\001' >illegal
reject(){
    local file=$1
    shift
    if "$@" <"$file" >out 2>err;then
        echo "unexpected acceptance of $file" >&2
        exit 1
    else
        [[ $? == 1 && ! -s out && -s err ]]
    fi
}
for v in mail bits;do
    "${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" "$nx/$v.cpp" -o "$v"
    "./$v" "$first" black <thirteen >reference
    grep -Fxq 'states 9 choices 4 white_moves 4 terminals 1' reference
    reject thirteen "bin/$v" "$first" black
    "./$v" "$second" black <twelve >reference
    grep -Fxq 'states 7 choices 3 white_moves 3 terminals 1' reference
    POLICY_STATES=7 "bin/$v" "$second" black <twelve >out
    cmp reference out
    for file in short extra illegal;do
        reject "$file" "bin/$v" "$second" black
    done
    reject twelve "bin/$v" "$second"
    for cap in 0 6 7x 768000001;do
        POLICY_STATES=$cap reject twelve "bin/$v" "$second" black
    done
    echo "$v passed twelve-man replay, thirteen-man rejection and malformed streams"
done
