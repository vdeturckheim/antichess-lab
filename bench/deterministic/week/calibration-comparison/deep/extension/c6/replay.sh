#!/usr/bin/env bash
# Array and bitboard replay from the complete move history.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh WEEK_BIN NEW_DIRECTORY" >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
base=$(cat "$here/root")
knight=${base}b1a1a6c7
after=${knight}b2b4
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
{ kids "$base";kids "$knight";kids "$after"; } >all
zstd -dc "$here/wins.zst" >trees
for verify in check bits;do
    /usr/bin/time -f "%e %M" -o "$verify.time" "$bin/$verify" <trees >"$verify.tsv"
    cmp "$verify.tsv" "$here/sign.tsv"
done
awk 'NR==FNR {if ($2!=1 || $3<1 || win[$1]++)exit 1;next}
     { if (seen[$1]++) exit 1; if (!($1 in win)) print $1; else delete win[$1]}
     END{if(length(win))exit 1}' check.tsv all >open
cmp open "$here/open"
awk -F'["\t]' '{print $1 "\t" $11}' trees >choices.tsv
cmp choices.tsv "$here/choices.tsv"
# Reordering would also break a checksum. Here an actual corruption must
# be rejected by both checkers, independent of stored output.
sed -n '1{s/"move":"...."/"move":"a1a1"/;p;q;}' trees >invalid
for verify in check bits;do
    if "$bin/$verify" <invalid >"$verify.bad" 2>"$verify.err";then exit 1;fi
done
awk -v s="$after" -v n="$knight" '{
  if (index($1,s)==1)white++
  else if(index($1,n)==1)black9++
  else black8++
}END{print black8 " Black wins at move 8, " black9 " at move 9, " white " White wins at move 10"}' check.tsv
