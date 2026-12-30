#!/usr/bin/env bash
# One zstd frame in index order. Fields 1 and 6 give job ID and move count.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: unpack.sh INDEX ARCHIVE NEW_DIRECTORY' >&2;exit 2; }
index=$(realpath "$1")
file=$(realpath "$2")
mkdir -p "$(dirname "$3")"
mkdir "$3";cd "$3"
cp "$index" index
zstd -qdc "$file" >stream
awk 'FILENAME=="index"{if(NF!=7||$1!~/^[1-9][0-9]*$/||seen[$1]++||$6!~/^[0-9]+$/)exit 1
         a[++m]=$1;left[m]=$6;next}
     {while(i<m&&!left[i])i++
      if(left[i]<=0)exit 1
      print > (a[i]".dag");if(--left[i]==0)close(a[i]".dag")}
     END{for(k=1;k<=m;k++)if(left[k])exit 1}' index stream
while read -r i rest;do
    if [[ ! -f "$i.dag" ]];then : >"$i.dag";fi
    zstd -qc "$i.dag" >"$i.zst"
done <index
