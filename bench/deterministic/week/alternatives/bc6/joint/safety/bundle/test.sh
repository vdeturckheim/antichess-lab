#!/usr/bin/env bash
# No table needed for replay. Optional third argument tests proposal, too.
set -euo pipefail
export LC_ALL=C POLICY_STATES=1000
[[ $# == 2 || $# == 3 ]] || { echo 'usage: test.sh BIN NEW_DIRECTORY [PROPOSER]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=${KD8_DIR:-$week/recovery/strike/nxh3/kd8}
bin=$(realpath "$1")
if [[ $# == 3 ]];then proposer=$(realpath "$3");fi
mkdir -- "$2"
cd "$2"
k=xc2c4b8c6g2g4b7b5c4b5g8f6b5c6f6g4c6d7g4h2h1h2e8d7h2h7h8h7d1a4d7e6a4a7a8a7a2a3a7a3b1a3d8d2c1d2h7h3f1h3e6d5h3c8f7f5c8f5g7g6f5g6f8h6d2h6
h=$k'd5c4a3c4e7e5c4e5'
printf '%s\n' "$h" "$k" >roots
printf '%s\n' "$k" "$h" >reverse
printf '%s\n' "$k" "$k" >duplicate
printf '%s\n' "$k" "$k"'d5d1' >illegal
printf '%s\n' "$k" "$k " >broken
printf '\001\002\002' >stream
printf '\002\001\002' >backwards
printf '\001\002' >short
printf '\001\002\002\000' >extra
printf '\377\002\002' >bad
# A repeated prefix at a second occurrence of the same board must fail
# even though the first, valid occurrence has already been enqueued.
bishop=$(cat "$nx/bishop.key")
printf '%s\n' "$bishop" >alone
printf '%s\n' "$bishop" "$bishop"'c1d2c2d3d2c1d3c2' >repeated
head -c 41 /dev/zero >cycle
: >empty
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
    program=$bin/$v
    POLICY_STATES=7 "$program" roots black <stream >"$v.out"
    grep -Fxq 'states 7 choices 3 white_moves 3 terminals 1' "$v.out"
    "$program" reverse black <backwards >other
    cmp other "$v.out"
    "$program" alone black <cycle >healthy
    grep -Fxq 'states 74 choices 41 white_moves 289 terminals 0' healthy
    reject cycle "$program" repeated black
    for file in bad short extra;do reject "$file" "$program" roots black;done
    for file in empty broken illegal duplicate;do reject backwards "$program" "$file" black;done
    POLICY_STATES=6 reject stream "$program" roots black
    reject stream "$program" roots
    echo "$v passed merged roots, cycles, history and stream rejection"
done
cmp mail.out bits.out
if [[ $# == 3 ]];then
    : "${WDL:?provide a WDL directory for proposer initialization}"
    mkdir seeds
    for i in 1 2;do printf '%s\n' "$h"'c7c6e5c6' >seeds/"$i";done
    "$proposer" roots seeds 1000 8 /dev/null black >generated
    cmp generated stream
    "$proposer" roots seeds 1000 8 short black >resumed
    cmp resumed stream
fi
