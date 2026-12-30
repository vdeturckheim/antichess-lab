#!/usr/bin/env bash
# Optional checks for the search tool, using WDL tables.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: test.sh DESCEND_BIN NEW_DIR' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
exe=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3f7f5c1g1h2g1bc3b4g1c5b4c5c8c7c5d5
export PILOT_SIGN=1 PILOT_SIDE=black WDL_PIECES=6 PILOT_PRUNE=6
unset PILOT_DESCEND
"$exe" "$k" 4 12500000 13 4 >plain 2>plain.log
[[ -s plain ]]
move=$(head -1 plain|cut -c263-266)
PILOT_DESCEND=$move "$exe" "$k" 4 12500000 13 4 >child 2>child.log
cmp child plain
if PILOT_DESCEND=a1a1 "$exe" "$k" 4 12500000 13 4 >wrong 2>wrong.log;then exit 1;fi
[[ ! -s wrong ]]
grep -Fq 'descendant outside searched tree' wrong.log
echo 'Ordinary output and chosen descendant agree. Illegal suffix rejected.'
