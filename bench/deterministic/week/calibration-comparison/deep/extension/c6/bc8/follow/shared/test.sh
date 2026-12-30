#!/usr/bin/env bash
# A forced reset has very different consequences on f3 and f4.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: test.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?Set WDL to the local table directories}"
here=$(cd "$(dirname "$0")"&&pwd)
p=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/build.sh" "$p" look
export PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=5 PILOT_DEFER_MISSING=1 PILOT_MERGE=first
unset PILOT_RESUME_MOVES PILOT_RESET_DEPTH
key=$(cat "$here/tiny.key")
export PILOT_RESUME_PREFIX=$here/tiny.drop
PILOT_DTZ_LOOKAHEAD=1 ./look "$key" "$here/tiny.key" 350000 candidate
cmp candidate/1.dag "$here/tiny.dag"
for v in verify verifybits;do
    printf '%s\t1\n' "$key" |"$p/white/$v" candidate|cmp - "$here/tiny.expected"
done
# A truncated stream must still fail each unmodified verifier.
mkdir truncated
head -n -1 candidate/1.dag >truncated/1.dag
for v in verify verifybits;do
    if printf '%s\t1\n' "$key" |"$p/white/$v" truncated 2>"$v.err";then
        echo "unexpected acceptance by $v" >&2;exit 1
    fi
done
