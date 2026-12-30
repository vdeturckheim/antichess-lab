#!/usr/bin/env bash
# Negative controls. Run with the result directory left by replay.sh.
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: test.sh REPLAY_RESULT' >&2;exit 2; }
cd "$1"
test -f VERIFIED
for mode in squares bits;do
    "./$mode" <known |cmp - "$mode.tsv"
    if head -4 known |"./$mode" > /dev/null;then exit 1;fi
    if { head -4 known;head -1 known; } |"./$mode" > /dev/null;then exit 1;fi
    if sed '1s/$/a1a1/' known |"./$mode" > /dev/null;then exit 1;fi
done
echo 'Each checker rejected a missing cut, duplicate cut and invalid history'
