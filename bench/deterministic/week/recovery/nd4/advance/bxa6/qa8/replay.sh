#!/usr/bin/env bash
# Verify each strategy in all histories, then audit the partial 2.d4 tree.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
bash "$d/../replay.sh" "$w" early
first=$(grep 'f2f3$' "$d/../queue")
src=${first%f2f3}
more=f2f3a8a6a2a6f8h6a6h6h8g8h6h7g8g2h7f7e8f7f1g2
zstd -qdc "$d/../../d4.zst" |awk -v p="$first" 'index($1,p)==1' >prior
zstd -qdc "$d/black.zst" >>prior
zstd -qdc "$d/white.zst" >counter
printf '%s\n' "${src}g2g3a8h1" "${src}b1a3a8a6" "${src}${more}"{e7g6,e7f5,e7d5} |cmp - <(cut -f1 counter)
na=b1a3a8g2f1g2e7d5g2d5f8a3d5f7e8f7
zstd -qdc "$d/more.zst" >misc
printf "%s\n" "${src}${more}e7g8h2h4g8h6g2f1h6f5" "${src}${na}a2a3"{h8e8,h8b8} "${src}${na}b2a3"{h8e8,h8b8,h8a8} |cmp - <(cut -f1 misc)
cat misc >>counter
grep -v 'f2f3$' early/open >open
grep 'f2f3$' early/open >roots
[[ $(wc -l <roots) == 4 ]]
transfer(){
  awk -v a="$src" -v b="$dst" 'index($1,a)!=1{exit 1}{print b substr($0,length(a)+1)}' "$1"
}
while read -r hist; do
  dst=${hist%f2f3}
  transfer prior >>black
  transfer counter >>white
  fork=${dst}${more}e7g8
  printf '%s\n' "${fork}g2f1" "${fork}h2h4g8h6g2f1" >>open
  printf '%s\n' "${fork}g2f1g8h6h2h4" "${fork}h2h4g8h6g2f1" >>paired
  printf '%s\n' "${dst}g2g3" "${dst}b1a3" >>tenth
  printf '%s\n' "${dst}g2g3a8a6" "${dst}b1a3a8g2" >>required
done <roots
for side in white black;do
  "$w/check" <"$side" >"$side.signed"
  "$w/bits" <"$side" |cmp - "$side.signed"
  awk -v s="$side" '$2!=1 || (s=="white")!=(length($1)%8==1){exit 1}{sum+=$3}
    END{print s,NR,sum; if(NR!=(s=="white"?44:132))exit 1}' "$side.signed"
done
cat early/signed black.signed >signed
bash "$d/../audit.sh" "$w" signed open
"$w/check" --positions <tenth |"$w/expand" |cut -f1 |sort >legal
{ cut -f1 white |awk 'length==81'; cat required; } |sort |cmp - legal
"$w/check" --positions <paired >boards
awk '{same[$2 FS $3 FS $4]++;clock[$5 FS $6]++}
  END{if(NR!=8 || length(same)!=1 || clock["h3 0"]!=4 || clock["- 2"]!=4)exit 1}' boards
# The en passant marker is inert. Compare each complete list of legal UCIs.
"$w/expand" <boards >moves
awk 'FILENAME==ARGV[1]{root[$1]=1;next}
  {p=substr($1,1,133);m=substr($1,134)
   if(!(p in root) || seen[p,m]++)exit 1
   n[m]++}
  END{if(!length(n))exit 1;for(m in n)if(n[m]!=8)exit 1}' paired moves
echo 'All eight reply restrictions and all four partial strategies replayed.'
