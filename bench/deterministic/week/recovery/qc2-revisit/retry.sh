#!/usr/bin/env bash
# Optional move discovery using an existing shared service. Replay is offline.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$3";cd "$3"
expand() { "$w/check" --positions|"$w/expand"|cut -f1; }
scout() { "$w/scout" "$owner" "$w/check" "$w/bits" "$1" "$2"; }
cut -f1 "$d/../ten4/live.gap"|expand >black
scout first 160000,1490000,6700000 <black
awk '!$5{print $1}' first/scores.tsv >next
test "$(wc -l <next)" = 5
expand <next |"$w/check" --positions|awk '{print $0"\t-1"}' |scout second 125000,1240000,5100000
awk '!$5{print $1,$2/$3}' second/scores.tsv |sort -k2,2nr |awk '!seen[substr($1,1,169)]++{print $1}' >advice
sed 's/$/a1b1/' next|sort|cmp - <(sort advice)
expand <advice |scout third 310000,2200000,10700000
cat first/proofs.tsv third/proofs.tsv >selected
"$w/check" <selected >sign
"$w/bits" <selected |cmp - sign
cut -f1,2 sign|sort|cmp - <(head -55 "$d/sign"|cut -f1,2|sort)
