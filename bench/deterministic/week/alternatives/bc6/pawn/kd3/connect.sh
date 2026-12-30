#!/usr/bin/env bash
# Supply the directory from replay.sh and an unused directory for join.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
[[ $# -ge 2 ]] || { echo 'usage: connect.sh REPLAY_DIR NEW_DIR [EXTRA_MANIFEST EXTRA_MOVES]...' >&2; exit 2; }
replay=$(realpath "$1")
out=$(realpath -m "$2");shift 2
root=$(cat "$here/root")
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/bridge/join.cpp" -o "$replay/join"
# Preserve the move-stream indices but leave out the original ...Nh6 choice.
awk -v k="$(cat "$here/old")" 'index($1,k)==1{$2=0} {print $1 "\t" $2}' "$replay/manifest" >"$replay/selected"
"$replay/join" "$root" /dev/null /dev/null "$out" "$replay/selected" "$replay/moves" "$@" >"$out.gaps"
if [[ -s "$out.gaps" ]];then
  cat "$out.gaps"
  exit 0
fi
printf '%s\t1\n' "$root" >"$out/manifest"
for name in verify verifybits;do
    "$replay/$name" "$out" <"$out/manifest" >"$out/$name.tsv"
done
cmp "$out/verify.tsv" "$out/verifybits.tsv"
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$out/verify.tsv"
cat "$out/verify.tsv"
