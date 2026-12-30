#!/usr/bin/env bash
# Selected search reruns. Retain partial rows separately from the archived proofs.
set -euo pipefail
export LC_ALL=C QUIET=16
unset D5_NO_SHARE
(($#==4)) || { echo "usage: search.sh BIN BUILD NEW_DIR LABEL" >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tools=$(realpath "$2")
mkdir -- "$3"
cd -- "$3"
line=$(awk -v tag="$4" '$1==tag{print;found++}END{if(found!=1)exit 1}' "$p/runs.tsv")
read -r label binary key target slots profile scale _ <<<"$line"
[[ $binary == split || $binary == wsplit ]]
if [[ $binary == wsplit ]]; then
    : "${WDL:?Set WDL to absolute colon-separated directories of antichess tables}"
    export WDL_PIECES=6
fi
"$tools/$binary" "$key" "$target" "$slots" "$profile" "$scale" 10 gaps >trees 2>log
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
cat log
awk -v k="$key" '$1==k{print "Root sign and nodes", $2,$3;f++}
    END{if(!f) print "No direct root certificate"}' signs
