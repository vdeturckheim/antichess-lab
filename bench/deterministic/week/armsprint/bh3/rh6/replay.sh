#!/usr/bin/env bash
# Offline. Neither a tablebase nor a running search engine is needed.
set -euo pipefail
export LC_ALL=C
if [[ $# != 3 ]]; then echo "usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY" >&2; exit 2; fi
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../..")
week="$repo/bench/deterministic/week"
mkdir "$3"
cd "$3"
base=$(cat "$d/base")
test "$base" = "$(cat "$d/../goal")"
# Verify the forced transitions from 11.Rh6 up through 13.Nxh3.
for len in 85 93 97; do
    echo "${base:0:len}" |"$w/check" --positions |"$w/expand"|cut -f1 |cmp - <(echo "${base:0:len+4}")
done
# Enumerate the full set of legal White choices after ...Rc8.
echo "${base}a8c8" |"$w/check" --positions |"$w/expand"|cut -f1 |sort >replies
mkdir black
zstd -qdc "$d/black.zst" >moves
test "$(wc -l <moves)" -eq "$(awk '{s+=$5}END{print s}' "$d/black.sign")"
exec 8<moves
i=0
while read -r k sign nodes states choices depth;do
   i=$((i+1))
   [[ "$sign" == 1 && "$choices" =~ ^[0-9]+$ ]]
   head -n "$choices" <&8 >"black/$i.dag"
   printf '%s\t1\t0\n' "$k" >>manifest
done <"$d/black.sign"
exec 8<&-
"$w/verify-dag" black <manifest >direct
"$w/verify-dag-bits" black <manifest|cmp - direct
cmp "$d/black.sign" direct
{ cut -f1 direct;cat "$d/gaps"; }|sort|cmp - replies
echo "13...Rc8, $i checked Black wins, $(wc -l <"$d/gaps") open"
# Decompress the White strategies. The h5 index has states, choices,
# forced choices. Only the unforced choices consume a byte in the archive.
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir white
zstd -qdc "$d/e6.zst" | ./ranks decode white "${base}e7e6" >white/1.dag
[[ $(head -1 white/1.dag) == e2e4 ]]
printf '%s\t1\n' "${base}e7e6" >wman
echo "${base}h6h5f2f3" |"$w/check" --positions |"$w/expand"|cut -f1|sort >h5legal
zstd -qdc "$d/h5.zst" >h5bytes
test "$(wc -c <h5bytes)" -eq "$(awk '{s+=$2-$3}END{print s}' "$d/h5-index.tsv")"
exec 8<h5bytes
i=1
while read -r k _;do
  i=$((i+1))
  n=$(awk -v row="$((i-1))" 'NR==row{print $2-$3}' "$d/h5-index.tsv")
  head -c "$n" <&8 | ./ranks decode white "$k" >"white/$i.dag" 2>>index
  printf '%s\t1\n' "$k" >>wman
done < <(tail -n+2 "$d/white.sign")
exec 8<&-
cmp "$d/h5-index.tsv" index
{ tail -n+2 wman |cut -f1;echo "${base}h6h5f2f3h5h4"; }|sort|cmp - h5legal
"$v/verify" white <wman >array
"$v/verifybits" white <wman >bits
cmp array bits
cmp "$d/white.sign" array
echo "White wins after 13...e6 and against 14/15 Black replies after 13...h5 14.Kf3"
