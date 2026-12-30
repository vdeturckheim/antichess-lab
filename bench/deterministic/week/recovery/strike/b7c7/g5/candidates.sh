#!/usr/bin/env bash
# Reproduce two partial Black strategies and select one history per board.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_REOPEN JOIN_MATERIAL JOIN_SKIP
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
zstd -qdc "$p/support.zst" >support
"$w/check" <support >sign
"$w/bits" <support |cmp - sign
awk '$2!=1 {exit 1} END{if(NR!=43)exit 1}' sign
root=$(cut -c1-61 "$p/manifest")
for m in h7h5 g8f6;do
    "$w/join" "$root$m" "$p/next.keys" support "$m" >>gaps
    [[ ! -e "$m/1.dag" ]]
done
cmp "$p/bottlenecks" gaps
cut -f1 gaps >assigned
"$w/check" --positions <"$p/next.keys" >before
"$w/check" --positions <assigned >positions
for f in before positions;do
    awk '$3!="b" {exit 1} {print $2,$3,$4,$5,$6,$7}' "$f" |sort -u >"$f.boards"
done
cmp before.boards positions.boards
[[ $(wc -l <before) == 8 && $(wc -l <positions) == 5 && $(wc -l <positions.boards) == 5 ]]
zstd -dcq "$p/found.zst" >found
"$w/check" <found >found.sign
"$w/bits" <found |cmp - found.sign
awk '$2!=1||$3!=4373{exit 1} END{if(NR!=1)exit 1}' found.sign
tail -1 assigned |cmp - <(cut -f1 found.sign)
# After the forced replies to all three 8...h5 histories, the positions
# including side, clocks and en passant square are identical.
head -3 "$p/next.keys" >h5
"$w/check" --positions <h5 |"$w/expand" >replies
[[ $(wc -l <replies) == 3 ]]
cut -c1-85 replies |cmp - h5
[[ $(cut -f2- replies|sort -u|wc -l) == 1 ]]
# The incoming histories must still be checked separately on proof reuse.
sed -n '1p;3p;4p' assigned >representatives
echo "Eight histories, five initial boards, one resolved and three research targets."
