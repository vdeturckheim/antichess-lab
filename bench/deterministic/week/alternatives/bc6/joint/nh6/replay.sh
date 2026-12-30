#!/usr/bin/env bash
# Assemble the White strategy with the precise 7.e3 history.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x "$white/verifybits" ]];then
    white=$PWD/white-tools
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
u=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2g8h6
f=${u}g2g4h6g4f1d3g4e3d3h7h8h7d2e3h7h2h1h2b7b5c4b5c8a6b5a6f7f5g1e2f5f4
mkdir cuts
zstd -qdc "$d/trees.zst" >trees
for tool in check bits;do
    "$w/$tool" <trees >"$tool.tsv"
    cmp "$d/trees.tsv" "$tool.tsv"
done
awk -v u="$u" 'index($1,u)!=1||$2!=1{exit 1}END{if(NR!=39)exit 1}' check.tsv
for n in {1..10};do zstd -qdc "$d/$n.dag.zst" >"cuts/$n.dag";done
zstd -qdc "$d/white16.zst" >cuts/11.dag
cut -f1,2 "$d/cuts.tsv" >cuts/manifest
awk -v u="$u" 'index($1,u)!=1||$2!=1{exit 1}END{if(NR!=10)exit 1}' cuts/manifest
printf '%s\t1\n' "$f" >>cuts/manifest
"$white/join" "$u" /dev/null trees merged cuts/manifest cuts >gaps
test ! -s gaps
printf '%s\t1\n' "$u" >merged/manifest
for v in verify verifybits;do
    "$white/$v" merged <merged/manifest >"merged/$v.tsv"
done
cmp merged/verify.tsv merged/verifybits.tsv
cut -f1,2 merged/verify.tsv |cmp - merged/manifest
cat merged/verify.tsv
for v in verify verifybits;do
    "$white/$v" cuts <cuts/manifest >"cuts/$v.tsv"
done
cmp cuts/verify.tsv cuts/verifybits.tsv
cut -f1,2 cuts/verify.tsv |cmp - cuts/manifest
head -10 cuts/verify.tsv |cmp - "$d/cuts.tsv"
tail -1 cuts/verify.tsv
{ cat merged/verify.tsv; tail -1 cuts/verify.tsv; } |cmp - "$d/results.tsv"
