#!/usr/bin/env bash
# Create all parent candidates from full histories in the proof stream.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: assemble.sh WEEK_BIN INPUT_TSV NEW_DIRECTORY' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
proof=$(realpath "$2")
mkdir "$3";cd "$3"
anchor=$(cat "$here/anchor")
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
for pawn in f7f6 g7g5 g7g6;do
    p=$anchor$pawn
    [[ $(kids "${p}b4b5") == "${p}b4b5c7b5" ]]
    [[ $(kids "${p}b4b5c7b5c1a3") == "${p}b4b5c7b5c1a3b5a3" ]]
    k=${p}b4b5c7b5c1a3b5a3d1a4
    for root in "$k" "${k}a3c2d2c2";do
        kids "$root"|awk -v p="$pawn" -v k="$root" '{print p "\t" k "\t" $1}' >>children
    done
    echo "$p" >>targets
done
# Parse promotion suffixes explicitly. All candidate prefixes must be legal
# when both independent engines read the input trees.
awk -v p="$anchor" '{
  k=$1
  if (index(k,p)!=1)exit 1
  while(length(k)>length(p)){
    print k
    k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
  }
  if(k!=p)exit 1
}' "$proof"|sort -u >parents
"$bin/combine" parents "$proof" >new
cat "$proof" new |awk '!seen[$1]++' >all
for v in check bits;do
    /usr/bin/time -f "%e %M" -o "$v.time" "$bin/$v" <all >"$v.tsv"
done
cmp check.tsv bits.tsv
awk 'NR==FNR{ok[$1]=$2;next}
     {if(ok[$3]==1){print $3 >"keys";n[$2]++}else print $3 >"open"
      m[$2]++;label[$2]=$1}
     END{for(k in m)print label[k] "\t" k "\t" (n[k]+0) "\t" m[k]}' check.tsv children |sort >counts
awk 'NR==FNR{take[$1]=1;next}$1 in take' keys all >selected
awk 'NR==FNR{take[$1]=1;next}$1 in take' targets all >closed
