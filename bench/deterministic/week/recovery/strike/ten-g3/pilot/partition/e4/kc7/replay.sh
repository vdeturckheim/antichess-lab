#!/usr/bin/env bash
# Reconstruct the eight strategies without any table files.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
z=$(realpath "$2")
mkdir "$3";cd "$3"
k=$(cut -f1 "$d/eighth.tsv")
[[ $k == *f7g6e3e4g5g4g1e2g4h3b8c7g6g7 ]]
root=${k%g6g7}
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
cut -f1,2 "$d/results.tsv" >manifest
head -7 manifest |cut -f1 |cmp - "$d/seven"
test "$(tail -1 manifest |cut -f1)" == "$k"
zstd -qdc "$d/all.zst" |awk '
    FILENAME==ARGV[1] {if(NF!=6||$2!=1||$5!~/^[1-9][0-9]*$/)exit 1; n[++rows]=$5;next}
    {if(!i)i=1;if(i>rows)exit 1;file=i".dag";print >file
     if(!--n[i]){close(file);++i}}
    END{if(rows!=8||i!=9)exit 1}
' "$d/results.tsv" -
"$z/verify" . <manifest >sign
"$z/verifybits" . <manifest |cmp - sign
cmp "$d/results.tsv" sign
echo "${root}h3h2" >open
cut -f1 sign >won
test "$(wc -l <legal)" == 9
cat won open |sort |cmp - legal
echo '8/9'
cat open
touch VERIFIED
