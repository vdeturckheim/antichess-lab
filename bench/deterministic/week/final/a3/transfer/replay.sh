#!/usr/bin/env bash
# Every result below starts at a full legal opening history.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2";cd "$2"
kids(){ echo "$1" | "$w/check" --positions | "$w/expand" |cut -f1 |sort; }
check(){
  "$w/check" <"$1" >"$1.sig"
  "$w/bits" <"$1" |cmp - "$1.sig"
  cmp "$1.sig" "$d/$1.tsv"
}
root=xc2c4b7b5c4b5d7d6a2a4c8h3g1h3g7g5h3g5
q=${root}d8d7
[[ $(kids "${root%????}") == "$root" ]]
zstd -qdc "$d/proofs.zst" >proofs
check proofs

# Every legal continuation to 6...Qxb5 gets a verdict, including
# White's alternatives to taking the queen with the advanced a-pawn.
printf '%s\n' "$q"{,g5f7,g5h7,g5f7d7b5,g5h7d7b5} |sort >parents
"$w/combine" parents proofs >combined
check combined
cut -f1 combined |cmp - parents
awk -v q="$q" '
   $1==q || length($1)==length(q)+8 {if($2!=1)exit 1;next}
   $2!=-1{exit 1}
' combined.sig
for m in g5h7 g5f7;do
  k=$q${m}d7b5
  awk -v k="$k" 'index($1,k)==1 {
    if($2!=($1==k "a4b5"?-1:1))exit 1
    print $1
  }' proofs.sig |sort |cmp - <(kids "$k")
done
awk -v r="$root" 'length($1)==length(r)+4 {
    if($2!=1)exit 1
    print $1
}' proofs.sig combined.sig |sort >known
[[ $(wc -l <known) == 19 ]]
printf '%s\n' "$root"{b8a6,b8c6} >gaps
sort known gaps |cmp - <(kids "$root")
echo 'White wins after 19 of 21 replies to 5.Nxg5. On 5...Qd7 either knight capture wins. After either 6...Qxb5 only 7.axb5 wins.'
