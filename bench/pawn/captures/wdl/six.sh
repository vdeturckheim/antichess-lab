#!/usr/bin/env bash
# One task per off-target multiset and representative pawn file.
set -euo pipefail
export LC_ALL=C
d=build/ternary
mkdir -p "$d/shards"
(cd build/cross-check/tables;md5sum --status -c ../manifest.md5)
(cd "$d/all";md5sum --status -c ../all.md5)
test "$(wc -l <"$d/all.md5")" -eq 630
ulimit -n 4096
if [[ $# == 0 ]];then set -- 1 2 3;fi
one(){
  local f=$1 m=$2 id="build/ternary/shards/$1-$2"
  if [[ -s $id.csv ]];then return;fi
  /usr/bin/time -f "$f,$m,%e,%M" -o "$id.time" build/ternary/target/release/pair-wdl \
    build/ternary/all "$m" "$f" >"$id.tmp"
  mv "$id.tmp" "$id.csv"
}
export -f one
for f in "$@";do
  [[ $f =~ ^[123]$ ]]
  awk -v f="$f" 'BEGIN{
    t="NBRQK"
    for(a=1;a<=5;a++)for(b=a;b<=5;b++)for(c=b;c<=5;c++)for(d=c;d<=5;d++)
      print 1+(a!=b)+(b!=c)+(c!=d),f,substr(t,a,1) substr(t,b,1) substr(t,c,1) substr(t,d,1)
  }' |sort -k1,1nr -k3,3 |cut -d" " -f2,3 |xargs -n2 -P "${JOBS:-12}" bash -ec 'one "$1" "$2"' _
done
