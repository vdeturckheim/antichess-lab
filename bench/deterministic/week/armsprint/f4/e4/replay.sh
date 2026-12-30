#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >tree.sign
"$w/bits" <trees |cmp - tree.sign
cmp tree.sign "$d/tree.sign"
awk '$2!=1 || seen[$1]++ { exit 1 }' tree.sign
# Regenerate every legal opponent option at each of the specified sites.
while read -r tag key;do
    echo "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |sort |
        awk -v name="$tag" '{print $1 "\t" name}'
done <"$d/groups" >inputs
cut -f1 inputs >keys
cut -d' ' -f2 "$d/groups" >hints
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN WDL_PIECES
"$w/join" --forest "$(cat "$d/root")" hints trees black <keys >arms
"$w/verify-dag" black <arms >signed
"$w/verify-dag-bits" black <arms |cmp - signed
cmp signed "$d/signed"
awk '$2!=1{exit 1}' signed
awk '!$2{print $1}' arms |cmp - "$d/uncovered"
# These separate strategies establish White wins, including counterexamples
# to Black plans that closed all but one of the White replies.
mkdir white
n=0
while read -r key sign rest; do
    ((++n))
    zstd -qdc "$d/$n.zst" >white/"$n.dag"
    printf '%s\t1\n' "$key"
done <"$d/white.sign" >manifest
"$v/verify" white <manifest >checked
cmp checked "$d/white.sign"
zstd -qdc "$d/other.zst" >other
"$w/check" <other >other.sign
"$w/bits" <other |cmp - other.sign
cmp other.sign "$d/other.sign"
awk '$2!=1{exit 1}' other.sign
"$w/check" --positions <"$d/root" |"$w/expand" |cut -f1 |sort >choices
awk 'NR==FNR{if($2==1)proved[$1]=1;next} !($1 in proved)' \
    <(cat other.sign checked) choices >open13
cmp open13 "$d/open13"
"${WHITE_BITS:-$v/verifybits}" white <manifest |cmp - checked
echo "PASS, both move generators agreed on each signed root."
