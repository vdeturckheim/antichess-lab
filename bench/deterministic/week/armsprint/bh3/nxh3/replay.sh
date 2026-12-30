#!/usr/bin/env bash
# Assess the 13.Nxh3 obligations from full opening histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
out=$(realpath "$3")
cd "$out"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o trees
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
g=$(cat "$d/../goal")
root=${g}e8d7
: >none
for f in short kd7 trap;do
  zstd -qdc "$d/$f.zst" |./trees decode >"$f.tsv"
  "$w/check" <"$f.tsv" >"$f.sign"
  "$w/bits" <"$f.tsv" |cmp - "$f.sign"
  awk '$2!=1{exit 1}' "$f.sign"
done
[[ $(wc -l <short.sign) == 6 && $(wc -l <kd7.sign) == 13 ]]
[[ $(cut -f1 trap.sign) == "${root}c6d7a8e8d7e8n" ]]
# The donor knight strategy was already archived by the earlier study.
args=()
for f in whn2 queen;do
  source=$d
  if [[ $f == whn2 ]];then source=$d/..;fi
  mkdir "$f"
  u=$(cut -f1 "$source/$f.sign")
  printf '%s\t1\n' "$u" >"$f/manifest"
  zstd -qdc "$source/$f.zst" | ./ranks decode white "$u" >"$f/1.dag"
  args+=("$f/manifest" "$f")
done
[[ $(cut -f1 whn2/manifest) == "${root}c6d7a8c8d7c8n" ]]
[[ $(cut -f1 queen/manifest) == "${root}c6d7a8e8d7e8q" ]]
"$white/join" "$root" none kd7.tsv main "${args[@]}" >gaps
[[ ! -s gaps && -s main/1.dag ]]
printf '%s\t1\n' "$root" >main/manifest
"$white/verify" main <main/manifest >root.sign
"$white/verifybits" main <main/manifest |cmp - root.sign
cmp "$d/root.sign" root.sign
awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' root.sign
printf '%s\n' "$g" |"$w/edges" >rows
cut -f2 edges.tsv |sort -u >all
cat root.sign short.sign |cut -f1 |sort -u >won
[[ $(wc -l <all) == 14 && $(wc -l <won) == 7 ]]
comm -13 all won >extra
[[ ! -s extra ]]
comm -23 all won |cmp - "$d/open"
echo 'PASS seven White wins after 13.Nxh3, including all replies under ...Kd7'
