#!/usr/bin/env bash
# Independently replay both move orders and assemble the Black strategy for Na3.
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"; cd "$2"
base=xc2c4b8c6
b=${base}d1b3b7b5b3b5c6b4b5d7e8d7
a=${base}d1a4b7b5a4b5c6b4b5d7e8d7
check(){
  "$w/check" <"$1" >"$1.sign"
  "$w/bits" <"$1" |cmp - "$1.sign"
  awk -v n="$2" -v s="$3" '$2!=s{exit 1} {total+=$3}END{if(NR!=n)exit 1;print FILENAME,NR,total}' "$1.sign"
}
dag(){
  "$w/verify-dag" "$1" <"$1/manifest" >"$1/result"
  "$w/verify-dag-bits" "$1" <"$1/manifest" |cmp - "$1/result"
  awk 'NF!=6||$2!=1{exit 1} END{if(NR!=1)exit 1}' "$1/result"
}
for pair in "b3 $b" "a4 $a";do
  read -r side k <<<"$pair"
  mkdir "$side";pushd "$side" >/dev/null
  for tag in fast leaves; do zstd -qdc "$d/$tag.zst" |sed "s/^$b/$k/" >"$tag.tsv"; done
  check fast.tsv 16 1
  check leaves.tsv 149 1
  cut -f1 leaves.tsv >paths
  for i in 1 2;do
    mkdir "$i"
    zstd -qdc "$d/$i.zst" >"$i/1.dag"
    sed -n "${i}p" "$d/end2" |sed "s/^$b/$k/" |awk '{print $1,1}' >"$i/manifest"
    dag "$i"
    cut -d' ' -f1 "$i/manifest" >>paths
  done
  echo "${k}b1a3" |"$w/join" --forest "${k}b1a3" paths leaves.tsv made 1/manifest 1 2/manifest 2 >manifest
  mv manifest made/manifest
  dag made
  awk -v r="${k}b1a3" '$1!=r||$4!=382616||$5!=205381||$6!=148{exit 1}' made/result
  cat made/result
  { cut -f1 fast.tsv;cut -f1 made/result; } |sort >solved
  echo "$k" |"$w/check" --positions |"$w/expand"|cut -f1|sort >legal
  printf '%s\n' "${k}a2a4" "${k}b1c3" >open
  cat solved open |sort |cmp - legal
  popd >/dev/null
done
cmp b3/made/1.dag a4/made/1.dag
echo 'Black wins after 17 of 19 fifth moves. 5.a4 and 5.Nc3 remain open.'
for pair in "b3 $b" "a4 $a";do
  read -r side k <<<"$pair"
  pushd "$side" >/dev/null
  for tag in ws bs d3 d5;do
    zstd -qdc "$d/$tag.zst" |sed "s/^$b/$k/" >"$tag.tsv"
  done
  check ws.tsv 64 -1
  check bs.tsv 18 1
  check d3.tsv 23 1
  check d5.tsv 6 1
  nc="${k}b1c3b4a2"
  ra="${nc}a1a2"
  ba="${ra}c8a6a2a6"
  a4="${k}a2a4"
  children(){ "$w/check" --positions |"$w/expand" |cut -f1|sort; }
  printf '%s\n' "$a4" "$ra" "$ba" |children >attacks
  printf '%s\n' "${a4}"{b4a2,b4d3,b4d5} "${ra}"{a8b8,c8a6} "${ba}"{a8b8,a8c8,d8b8} >untested
  { cut -f1 ws.tsv |sed 's/....$//'; cat untested; } |sort |cmp - attacks
  e6="${nc}c3a2e7e6"
  rb="${ra}a8b8a2a7b8b2"
  printf '%s\n' "$e6" "$rb" |children >defenses
  printf '%s\n' "${e6}"{a2b4,c4c5} "${rb}a7c7" >gaps
  { cut -f1 bs.tsv; cat gaps; } |sort |cmp - defenses
  for tag in d3 d5; do
    sed "s/^$b/$k/" "$d/$tag.key" >"$tag.key"
    { cut -f1 "$tag.tsv";cat "$tag.key"; } >"$tag.paths"
    "$w/join" "$a4" "$tag.paths" "$tag.tsv" "partial-$tag" >"$tag.frontier"
    awk '$2!="missing"{exit 1} {print $1}' "$tag.frontier" |cmp - "$tag.key"
    cat "$tag.frontier"
  done
  popd >/dev/null
done
for pair in "b3 $b" "a4 $a";do
  read -r side k <<<"$pair"
  pushd "$side" >/dev/null
  sed "s/^$b/$k/" "$d/q12.keys" >q12.keys
  sed "s/^$b/$k/" "$d/qplus.keys" >qplus.keys
  zstd -qdc "$d/qplus.zst" | sed "s/^$b/$k/" >qplus.tsv
  check qplus.tsv 45 1
  x=$(cat d3.key)
  echo "${x}a8g2" |children >queen
  { cut -f1 qplus.tsv |awk -v l="$(wc -c <d3.key)" 'length($1)==l+7'; cat q12.keys; } |sort |cmp - queen
  { cut -f1 qplus.tsv; cat qplus.keys; } >qplus.paths
  "$w/join" "$x" qplus.paths qplus.tsv extras >qplus.frontier
  awk '$2!="missing"{exit 1} {print $1}' qplus.frontier |sort |cmp - qplus.keys
  popd >/dev/null
done
