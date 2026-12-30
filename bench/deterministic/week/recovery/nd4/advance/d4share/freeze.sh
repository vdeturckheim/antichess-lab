#!/usr/bin/env bash
# Extract an explicit partial strategy from a graph and a consistent
# read-only SQLite backup. The snapshot is untrusted until replay.sh.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 4 ]] || { echo 'usage: freeze.sh BIN BOOK GRAPH NEW_OUTPUT' >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../../../../.." && pwd)}
week=$repo/bench/deterministic/week
w=$(realpath "$1")
db=$(realpath "$2")
plan=$(realpath "$3")
mkdir "$4"
cd "$4"
case $plan in
    *.zst) zstd -qdc "$plan" >plan ;;
    *) cp -- "$plan" plan ;;
esac
sqlite3 -readonly "$db" '.timeout 5000' ".backup 'snapshot.db'"
"$w/book" snapshot.db check
# The repair implementation has no library build flag. Include only its
# policy evaluator, without altering that source or its installed binary.
sed '/^int main(/,$d' "$week/repair.cpp" >repair.inc
cc=("${CXX:-g++}" -O3 -std=c++23 -I. -I"$repo" -I"$week" -I"$repo/bench/hard-search" -I"$w/jobs")
if [[ -n ${SQLITE_INCLUDE:-} ]];then cc+=(-I"$SQLITE_INCLUDE");fi
"${cc[@]}" "$p/freeze.cpp" -l:libsqlite3.so.0 -lzstd -o freeze
./freeze snapshot.db xc2c4b8c6d2d4c6d4d1d4g7g5c1g5 plan selected |tee totals.tsv
"$w/check" <selected/support.tsv >signs
"$w/bits" <selected/support.tsv|cmp - signs
