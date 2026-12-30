#!/usr/bin/env bash
# Optional single certificate for the parent already covered by replay.sh.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: join.sh WEEK_BIN REPLAY_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
replay=$(realpath "$2")
target=$(realpath -m "$3")
key=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4c3c2h7g5
"$week/join" "$key" /dev/null "$replay/trees" "$target" \
    "$replay/re4/manifest" "$replay/re4" "$replay/ne6/manifest" "$replay/ne6"
cd "$target"
printf '%s\t1\n' "$key" >manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/parent.sign"
done
awk -v k="$key" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify-dag.tsv
sha256sum -c "$here/parent.sha256"
