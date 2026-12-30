#!/usr/bin/env bash
# Investigate two deeper frontiers without changing the active schedule.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: probes.sh BIN JOINT_SOURCE FORK_OUTPUT NEW_DIR' >&2;exit 2; }
w=$(realpath "$1"); audit=$(realpath "$2/audit"); f=$(realpath "$3")
s=$(cd "$(dirname "$0")" && pwd)
[[ -e $f/COMPLETE ]]
mkdir "$4";cd "$4"
check(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1"|cmp - "$1.sign"
    awk '$2!=1{exit 1}' "$1.sign"
}
zstd -qdc "$s/further.zst" >deeper
check deeper
[[ $(wc -l <deeper) == 31 && $(wc -l <"$s/deferred") == 4 ]]
cat "$f/support" deeper >support
awk '!/e7d6h7g8d8c7g8f8c7b6f8d6$/' "$f/gaps" >gaps
cat "$s/deferred" >>gaps
"$audit" support gaps >active
zstd -qdc "$s/eleven.zst" >eleven
first=$(head -1 "$f/meeting")
while read -r target;do
    sed "s/^$first/$target/" eleven >candidate
    check candidate
    printf '%s\n' "$target" | "$w/edges" >grandchildren
    cut -f2 edges.tsv |sort -u >options
    cut -f1 candidate.sign |sort >certified
    [[ $(wc -l <options) == 18 && $(wc -l <certified) == 11 ]]
    comm -23 options certified >>pending
done <"$f/meeting"
[[ $(wc -l <pending) == 28 ]]
echo '31 deeper witnesses, four deferred. 11 of 18 checked on all four histories.'
