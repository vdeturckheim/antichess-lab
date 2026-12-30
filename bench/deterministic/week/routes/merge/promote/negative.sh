#!/usr/bin/env bash
# Fast path and stream corruption tests using replay.sh's scratch directory.
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: negative.sh REPLAY_DIRECTORY' >&2;exit 2; }
cd "$1"
q=xc2c4b7b5c4b5d7d6d1a4c8h3g2h3b8c6b5c6g8h6a4a7a8a7a2a3a7a3b2a3h6g4h3g4f7f5g4f5e7e6f5e6e8f7e6f7d8d7c6d7h8g8
k=${q}f7g8b
for v in mail bits;do
    test -x "./path-$v" && test -x "./safe-$v"
    "./path-$v" "$q" "$k" >/dev/null
    if "./path-$v" "$q" "${q}f7g8" >/dev/null 2>&1;then exit 1;fi
    if "./path-$v" "$k" "${k}f8e7g8f7" >/dev/null 2>&1;then exit 1;fi
    "./safe-$v" "${k}c7c5" <c7c5.policy >/dev/null
    if "./safe-$v" "${k}c7c5" </dev/null >/dev/null 2>&1;then exit 1;fi
    if { cat c7c5.policy;printf x; } | "./safe-$v" "${k}c7c5" >/dev/null 2>&1;then exit 1;fi
done
echo 'Both replayers rejected the missing promotion choice, quiet evasion, empty and overlong policies.'
