#!/usr/bin/env bash
# Optional rediscovery of the four-piece exit, using local tables.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: guide.sh PILOT_BUILD WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
pilot=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3";cd "$3"
export PILOT_SIDE=black PILOT_SIGN=-1 PILOT_DEFER_MISSING=1 PILOT_MERGE=first WDL_PIECES=6
: "${WDL:?Set WDL to a colon-separated list of absolute tablebase directories.}"
cut -f1 "$here/endgame.tsv" >key
/usr/bin/time -o guide.time -f 'guide\t%e\t%M' "$pilot/finish-small" "$(cat key)" key 4500000 end >guide.log
for v in verify-dag verify-dag-bits;do
    "$bin/$v" end <"$here/endgame.tsv" >"$v.tsv"
done
cmp verify-dag.tsv verify-dag-bits.tsv
awk 'NR!=1||NF!=6||$2!=-1{exit 1} END{if(NR!=1)exit 1}' verify-dag.tsv
cat verify-dag.tsv
