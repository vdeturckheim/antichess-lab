#!/usr/bin/env bash
# Recreate the exact 17-move set and verify the 15 White strategies.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh BIN WHITE NEW_DIR' >&2; exit 2; }
w=$(realpath "$1")
white=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3"
cd "$3"
key=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3
echo "$key" | "$w/check" --positions | "$w/expand" |cut -f1 |sort >legal
cut -f1 "$d/scores.tsv" |sort |cmp - legal
zstd -qdc "$d/wins.zst" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1 || NF!=3{exit 1}END{if(NR!=14)exit 1}' signs
awk '$5==1{print $1}' "$d/scores.tsv" |cmp - <(cut -f1 signs)
mkdir knight
zstd -qdc "$d/knight.zst" >knight/1.dag
printf '%s\t1\n' "${key}g8h6" >knight/manifest
for v in verify verifybits;do
    "$white/$v" knight <knight/manifest >"$v.out"
    cmp "$v.out" "$d/result"
done
awk -v k="${key}g8h6" '$1!=k || $2!=1 || NF!=6 {exit 1}END{if(NR!=1)exit 1}' verify.out
cut -f1 signs verify.out |sort >verified
[[ $(wc -l <legal) == 17 && $(wc -l <verified) == 15 ]]
comm -13 legal verified >unexpected
test ! -s unexpected
comm -23 legal verified >pending
printf '%s\n' "${key}b7b5" "${key}d8c7" |cmp - pending
echo "15/17 White wins after 9.Kc3. Pending 9...b5 and 9...Qc7."
