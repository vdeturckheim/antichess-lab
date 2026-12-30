#!/usr/bin/env bash
# The sole White capture adds one move to the archived strategy.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(cut -f1 "$d/../../ten4/turn2.gap")
[[ $k == *b7c8ba7a6c8a6 ]]
alt=${k/c4d5e6d5e4d5/e4d5e6d5c4d5}
[[ $k != "$alt" ]]
mkdir leaf parent
zstd -qdc "$d/white.zst" >leaf/1.dag
{ echo c8a6;cat leaf/1.dag; } >parent/1.dag
ln parent/1.dag parent/2.dag
printf '%s\t1\n' "$k" >leaf/manifest
printf '%s\t1\n' "${k%c8a6}" "${alt%c8a6}" >parent/manifest
for stage in leaf parent;do
    "$v/verify" "$stage" <"$stage/manifest" >"$stage/check"
    "$v/verifybits" "$stage" <"$stage/manifest" |cmp - "$stage/check"
    cut -f1 "$stage/manifest"|cmp - <(cut -f1 "$stage/check")
done
cmp leaf/check "$d/sign"
awk 'NF!=6||$2!=1||$4!=2624974||$5!=1699420{exit 1} END{if(NR!=2)exit 1}' parent/check
cat parent/check
