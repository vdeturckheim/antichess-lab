#!/usr/bin/env bash
# Recover exactly what the proposed Black path depends on, then challenge it.
set -euo pipefail
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_BIN MERGE_BIN NEW_DIR" >&2; exit 2; }
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
mkdir -- "$3"
cd "$3"
k=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3g1f3
target=${k}b8c6b5c6g7g5f3g5a8c8g5f7e8f7h2h6g8h6g2g4h6g4e1f2g4f2e2e4f2e4f1a6e4d2c1d2
validate(){
    "$w/check" <"$1" >"$1.checked"
    "$w/bits" <"$1" |cmp - "$1.checked"
}
kids(){ "$w/check" --positions |"$w/expand" |cut -f1 |sort; }
zstd -qdc "$d/rank3/support.zst" |"$b/trees" decode >support
validate support
[[ $(wc -l <support) == 57 ]]
for i in 0 1 2 3;do
    zstd -qdc "$d/rank$i/batch.zst" >"batch$i"
    validate "batch$i"
    cmp "$d/rank$i/signed" "batch$i.checked"
done
cat support batch{0,1,2,3} >all
[[ $(wc -l <all) == 144 && $(cut -f1 all |sort -u |wc -l) == 144 ]]
echo "$target" |"$b/siblings" "$k" parents |sort >needed
awk -F'\t' 'FILENAME==ARGV[1]{a[$1];next}$1 in a' needed all >selected
validate selected
cut -f1 selected.checked |sort |cmp - needed
awk '$2!=1{exit 1}END{if(NR!=73)exit 1}' selected.checked
echo '73 White alternatives lose along this proposed Black strategy from 7.Nxf3.'
echo "$target" |kids >options
[[ $(wc -l <options) == 15 ]]
"$w/combine" options all >counters
validate counters
awk '$2!=1{exit 1}END{if(NR!=12)exit 1}' counters.checked
comm -23 options <(cut -f1 counters.checked |sort -u) >open
printf '%s\n' "$target"{f7g6,f7g7,f8h6} |cmp - open
echo '12 of 15 Black moves lose after 16.Bxd2. Kg6, Kg7 and Bh6 remain.'
for m in f7g6 f7g7;do
    p=$target$m
    [[ $(echo "$p"|kids) == "${p}a6c8" ]]
    [[ $(echo "${p}a6c8"|kids) == "${p}a6c8d8c8" ]]
    echo "${p}a6c8d8c8" |kids >"$m.legal"
    [[ $(wc -l <"$m.legal") == 15 ]]
    awk -F'\t' 'FILENAME==ARGV[1]{a[$1];next}$1 in a' "$m.legal" all >"$m.proved"
    validate "$m.proved"
    n=10
    if [[ $m == f7g7 ]];then n=11;fi
    awk -v n="$n" '$2!=1{exit 1}END{if(NR!=n)exit 1}' "$m.proved.checked"
    comm -23 "$m.legal" <(cut -f1 "$m.proved.checked" |sort) >"$m.open"
    echo "$m and the forced captures leave $((15-n)) White moves to test."
done
echo "${target}f8h6" |kids >bishop
printf '%s\n' "${target}f8h6"{a6c8,d2h6} |cmp - bishop
awk -v key="${target}f8h6a6c8" '$1==key' all >capture
validate capture
awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' capture.checked
echo 'After 16...Bh6, 17.Bxc8 loses. 17.Bxh6 remains.'
