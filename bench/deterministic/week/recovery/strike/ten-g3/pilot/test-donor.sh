#!/usr/bin/env bash
# Fixed White fixture. WDL must include the example tables.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_DEFER_MISSING PILOT_RESET_DEPTH
unset PILOT_PATH_LIMIT PILOT_REPLAN PILOT_GRAFT PILOT_MERGE PILOT_DONOR_KEY PILOT_DONOR_MOVES
[[ $# == 2 ]] || { echo "usage: test-donor.sh PILOT_BIN NEW_DIR" >&2;exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir -- "$2"
cd "$2"
bash "$p/pin.sh" example full
export WDL=$PWD/full
k=$(head -1 "$p/../ne7/g6.keys")
printf '%s\n' "$k" >empty-plan
printf '%s\t1\n' "$k" >manifest
head -1 "$p/sign.tsv" >expected
zstd -qdc "$p/example.zst" >moves
head -1 moves >short
sed '1s/.*/?/' moves >hole
sed '1s/.*/a1a1/' moves >illegal
{ cat moves;echo g5f7; } >trailing
for exe in finish finish-small;do
    (
        fail(){
            local dir="$exe-$1"
            if "$bin/$exe" "$k" empty-plan 1 "$dir" >"$dir.out" 2>"$dir.log";then
                echo "accepted $dir" >&2;exit 1
            fi
            [[ ! -e $dir/1.dag ]]
        }
        fail no-hints
        PILOT_DONOR_KEY=$k fail key-only
        PILOT_DONOR_MOVES=moves fail stream-only
        export PILOT_DONOR_KEY=$k
        for bad in short hole illegal trailing missing;do PILOT_DONOR_MOVES=$bad fail "$bad";done
        export PILOT_DONOR_MOVES=moves
        "$bin/$exe" "$k" empty-plan 1 "$exe-ok" >"$exe.stats" 2>"$exe.log"
        cmp moves "$exe-ok/1.dag"
        for v in verify verifybits;do "$bin/white/$v" "$exe-ok" <manifest |cmp - expected;done
    )
done
echo 'donor controls passed'
