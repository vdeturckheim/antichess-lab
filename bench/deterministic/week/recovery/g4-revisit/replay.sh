#!/usr/bin/env bash
# Usage: replay.sh WEEK_BIN WHITE_BIN NEW_OUT
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1
[[ $# == 3 ]]
w=$(realpath "$1")
white=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
(cd "$d" && sha256sum --quiet -c SHA256SUMS)
mkdir "$3"
cd "$3"
r=xc2c4b8c6g2g4
q=${r}d7d5c4d5
x=${q}c8g4d5c6
a=${x}b7c6d1a4d8d2b1d2g4e2a4a7a8a7g1e2a7a2a1a2
b=${x}b7c6d1a4g4e2g1e2d8d2a4a7a8a7b1d2a7a2a1a2
c=${x}d8d2b1d2b7c6d1a4g4e2a4a7a8a7g1e2a7a2a1a2
for k in "$a" "$b" "$c";do echo "$k";done | "$w/check" --positions >orders
[[ $(cut -f2 orders |sort -u|wc -l) == 1 && $(wc -l <orders) == 3 ]]
expand() { "$w/check" --positions |"$w/expand"|cut -f1|sort; }
trees(){
  zstd -dcq "$d/$1.zst" >"$1.tsv"
  "$w/check" <"$1.tsv" >"$1.sign"
  "$w/bits" <"$1.tsv" |cmp - "$1.sign"
  "$w/check" --positions < <(cut -f1 "$1.tsv") |paste "$1.sign" - |
    awk -F'\t' -v n="$2" '$1!=$4 || $2!=($5~/ w / ? 1 : -1){exit 1}
      {nn+=$3}END{if(NR!=n)exit 1;print "trees",NR,nn}'
}
# Every refutation is a complete White win one move after Black's choice.
trees census 83
: >selected
while read -r label root solved total;do
  echo "$root" |expand >"$label.legal"
  awk -v k="$root" 'index($1,k)==1 && length($1)==length(k)+8 {print $1}' census.sign >"$label.wins"
  [[ $(wc -l <"$label.legal") == "$total" && $(wc -l <"$label.wins") == "$solved" ]]
  sed 's/....$//' "$label.wins"|sort >"$label.refuted"
  comm -23 "$label.legal" "$label.refuted" >"$label.open"
  cat "$label.refuted" "$label.open" |sort|cmp - "$label.legal"
  cat "$label.wins" >>selected
  echo "$label $solved/$total"
done <"$d/groups"
sort selected |cmp - <(cut -f1 census.sign|sort)
# Certify every solved reply from a fresh full history.
forest(){
  local k=$1 name=$2 count=$3
  echo "$k" |expand >"$name.replies"
  "$white/join" --forest "$q" plans support.tsv "$name" <"$name.replies" >"$name.rows"
  cut -f1 "$name.rows"|cmp - "$name.replies"
  "$white/verify" "$name" <"$name.rows" >"$name.sign"
  "$white/verifybits" "$name" <"$name.rows"|cmp - "$name.sign"
  awk -v n="$count" 'NF!=6||$2!=1{exit 1}END{if(NR!=n)exit 1}' "$name.sign"
  awk '$2==0{print $1}' "$name.rows" >"$name.open"
  printf '%s %s/%s\n' "$name" "$count" "$(wc -l <"$name.replies")"
}
trees support 77
cp "$d/paths" plans
for pair in "a $a" "b $b" "c $c"; do
  read -r name k <<<"$pair"
  forest "$k" "$name" 12
  echo "${k}c6c5" |cmp - "$name.open"
done
for name in b c;do
  cut -f2- "$name.sign"|cmp - <(cut -f2- a.sign)
done
# Check the entire incomplete opening and require a precise missing edge.
missing(){
  local log=$1 tail=$2 status=0
  "$white/join" "$q" plans support.tsv "$log" >"$log.gaps" || status=$?
  [[ $status == 2 ]]
  awk '$2!="missing"{exit 1}{print $1}' "$log.gaps"|cmp - <(echo "$tail")
  cat "$log.gaps"
}
common=${a}c6c5b2b4c5b4e2c3b4c3
missing first "${common}a2a4c3d2"
trees promotions 10
cat promotions.tsv >>support.tsv
p=${common}h1g1c3d2g1g7
sed -i '/b4c3a2a4$/d' plans
echo "$p" >>plans
forest "$p" promotion 10
echo "${p}f8g7" |cmp - promotion.open
missing second "${p}f8g7"
# Both captures other than 14.Kxd2 lose for White.
zstd -qdc "$d/black.zst" >black.tsv
"$w/check" <black.tsv >black.sign
"$w/bits" <black.tsv |cmp - black.sign
awk '$2!=1{exit 1}END{if(NR!=2)exit 1}' black.sign
{ cut -f1 black.sign;echo "${p}f8g7e1d2"; } |sort |cmp - <(echo "${p}f8g7"|expand)
trees after 15
cat after.tsv >>support.tsv
echo "${p}f8g7e1d2" >>plans
forest "${p}f8g7e1d2" king 15
printf '%s\n' "${p}f8g7e1d2"{e7e5,g7a1,g7b2,g7c3,g7f8,g8f6} |sort |cmp - king.open
trees both 54
cat both.tsv >>support.tsv
forest "${common}a2a4c3d2c1d2" bishop 9
forest "${common}a2a4c3d2e1d2" otherKing 11
