#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$p/../../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
key=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5
printf '%s\t1\n' "$key" |cmp - "$p/manifest"
zstd -dcq "$p/proof.zst" >1.dag
for program in verify verifybits;do
    "$white/$program" . <"$p/manifest" >"$program.result"
    cmp "$p/sign.tsv" "$program.result"
done
"${CXX:-g++}" -std=c++23 -O3 -I"$white" -I"$repo" -I"$repo/bench/hard-search" \
    "$p/../../ten-g3/follow/trace.cpp" -o trace
./trace "$key" 1.dag <"$p/lines.uci"
children(){ "$w/check" --positions|"$w/expand"|cut -f1|sort -u; }
echo "${key%????}"|children >eight
echo "${key}h1h7"|children|cmp - <(echo "${key}h1h7h8h7")
echo "${key}h1h7h8h7c8e8"|children >ten
[[ $(wc -l <eight) == 16 && $(wc -l <ten) == 21 ]]
awk -F, 'NF==6 {if(!$5)exit 1;print $1}' "$p/siblings.log" |sort >unresolved
{ echo "$key";cat unresolved; }|sort|cmp - eight
awk 'NF!=7 || $1!=NR-1 || $2!=4 || $3!=0 || $5!=0 {exit 1}
     END {if(NR!=4) exit 1}' "$p/gpu.times"
echo "8...g5 loses to 9.Rxh7. All 21 Black replies to 10.Qxe8 are covered."
cat verify.result
