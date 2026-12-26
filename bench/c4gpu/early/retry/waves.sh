#!/bin/bash
# Run with the h3 sweep directory. Requires GNU tar with zstd.
set -euo pipefail
export LC_ALL=C
cd "$1"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
for w in {1..24};do
  f=waves/$w
  test -e "$f/complete"
  if [[ -f $f/records.tar.zst ]]; then
    mkdir "$d/$w"
    tar --zstd -xf "$f/records.tar.zst" -C "$d/$w"
    f=$d/$w
  fi
  for part in scout focus;do
    awk -v w="$w" -v p="$part" '{print w,p,$0}' "$f/$part"/job????.score
  done
done | awk '
  $3 in finished{next}
  $2=="focus" && ($3 in last) {print "h3",$1,$3,last[$3],$7}
  $7==0 {last[$3]=$4" "$5" "$6}
  $7!=0 {finished[$3]=1}
'
