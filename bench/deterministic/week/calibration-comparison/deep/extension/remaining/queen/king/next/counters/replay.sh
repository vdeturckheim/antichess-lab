#!/usr/bin/env bash
# The checks distinguish +/- relative to the side to play from the winning colour.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
expand(){ "$w/check" --positions |"$w/expand" |cut -f1 |sort; }
both(){
    "$w/check" <"$1" >"$1.tsv"
    "$w/bits" <"$1" |cmp - "$1.tsv"
    awk 'NF!=3||($2!=1&&$2!=-1)||seen[$1]++{exit 1}' "$1.tsv"
}
k=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2e1e2b8d7c2c7d8c7a2a4c7c1b5b6c1b2b6a7a8a7a1a2a7a4a2a4b2d2e2d2
printf '%s\n' "${k}e7e5" "${k}g7g5" "${k}e8d8" >roots
expand <roots >moves
expand <moves >replies
for s in search trees signs;do zstd -qdc "$d/$s.zst" >"$s";done
cut -d' ' -f1 search |sort |cmp - replies
awk '$2!=212000||$3!=16||$4!=4||$5!=0{exit 1} $10==1{print $1}' search >selected
cut -f1 trees |cmp - selected
both trees
cmp signs trees.tsv

# A White-to-play negative child is enough to refute the particular White move.
awk -F'\t' 'NR==FNR{if($2==-1)neg[$1]=1;next}$1 in neg' signs trees >negative
"$w/combine" moves negative >countered
both countered
cmp countered.tsv "$d/countered.tsv"
awk '$2!=1{exit 1} END{if(NR!=53)exit 1}' countered.tsv
cat "$d/unsettled" <(cut -f1 countered.tsv) |sort |cmp - moves
for r in $(cat roots);do
    echo "$r" |expand >legal
    echo "$r $(comm -12 legal <(cut -f1 countered.tsv |sort)|wc -l)/$(wc -l <legal)"
done
# Nf3 examples. Rebuild 13...Nb8 by transferring a verified 13...Kd8 from the other order.
zstd -qdc "$d/all.zst" >part
zstd -qdc "$d/../base.zst" |awk -F'\t' -v k="$k" '$1==k"d7b8g1f3e8d8"{print k"e8d8g1f3d7b8\t"$2}' >>part
sort part >all
both all
cmp all.tsv "$d/all.tsv"
echo "${k}e8d8g1f3" |expand |cmp - <(cut -f1 all)
awk '$2==1{w++} $2==-1{b++} END{if(w!=18||b!=1)exit 1}' all.tsv

cp "$d/f3" controls
both controls
awk '$2!=-1{exit 1} END{if(NR!=5)exit 1}' controls.tsv
sed 's/$/g1f3/' roots >three
"$w/combine" three controls >refuted
both refuted
cmp refuted.tsv "$d/f3.tsv"
awk '$2!=1{exit 1}' refuted.tsv
cut -f1 refuted.tsv |sort |cmp - <(sort three)

# A separate completed policy after 12...e5 13.Rh4 Ndf6. The manifest flag
# indicates the presence of a certificate, not the side-to-play winning sign.
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
mkdir child
parent=${k}e7e5a4h4
echo "${parent}d7f6" >plan
zstd -qdc "$d/rh4.zst" >child/1.dag
printf '%s\t1\n' "${parent}d7f6" >child/manifest
"$w/join" "$parent" plan /dev/null merged child/manifest child >missing
test ! -s missing
printf '%s\t1\n' "$parent" >merged/manifest
for s in child merged;do
    for v in verify-dag verify-dag-bits;do
        "$w/$v" "$s" <"$s/manifest" >"$s/$v"
    done
    cmp "$s/verify-dag" "$s/verify-dag-bits"
done
cat child/verify-dag merged/verify-dag |cmp - "$d/rh4.tsv"
awk 'NR==1&&$2!=-1{exit 1} NR==2&&$2!=1{exit 1} END{if(NR!=2)exit 1}' "$d/rh4.tsv"
cat "$d/bypass" <(cut -f1 countered.tsv merged/manifest) |sort |cmp - moves
echo "Additional Black win after $parent"
touch VERIFIED
