#!/usr/bin/env bash
# Independent verification of promotion choices from the complete opening history.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../../..")
week="$repo/bench/deterministic/week"
mkdir "$3"
cd "$3"
out=$PWD
bash "$d/../promotions.sh" "$w" "$v" matrix
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
base=$(cat "$d/../base")
verify(){
 local k=$1 tag dir
 tag=${k:105:4}
 dir="$out/$tag"
 [[ "$k" == "${base}a8c8${tag}e8d7c6d7a7a6" ]]
 grep -Fxq "$k" "$out/matrix/parents"
 mkdir "$dir"
 cd "$dir"
 zstd -qdc "$d/$tag.zst" | "$out/ranks" decode white "$k" >1.dag
 [[ $(head -1 1.dag) == d7c8n ]]
 printf '%s\t1\n' "$k" >manifest
 "$v/verify" . <manifest >array
 "$v/verifybits" . <manifest >bits
 cmp array bits
 if grep -Fxq "$k" "$out/matrix/single"; then
   grep -Fxq "${k}d7c8n" "$out/matrix/unknown"
   echo "$k" >unique
 fi
}
export -f verify
export out v d base
cut -f1 "$d/sign" |xargs -r -n1 -P "${REPLAY_JOBS:-1}" bash -eu -o pipefail -c 'verify "$1"' _
cat ????/array|sort >got
sort "$d/sign" | cmp - got
cat ????/unique|sort >only
cmp "$d/only" only
echo "$(wc -l <got) White wins against 15...a6, $(wc -l <only) with 16.dxc8=N as the only winning promotion"
# Same Kf3 position by three move orders. Repeat both checks on each history.
printf '%s\n' "${base}a8c8f2f3e8d7c6d7a7a6" "${base}a7a6f2f3e8d7c6d7a8c8" "${base}e8d7c6d7a7a6f2f3a8c8" >orders
"$w/check" --positions <orders >positions
test "$(awk '{print $2,$3,$4,$5}' positions |sort -u|wc -l)" == 1
test "$(awk '{print $6}' positions|sort -u|xargs)" = '0 1 2'
mkdir orders-white orders-black
i=0
j=0
while read -r key;do
 i=$((i+1))
 ln f2f3/1.dag "orders-white/$i.dag"
 printf '%s\t1\n' "$key" >>whitechecks
 echo "$key" |"$w/check" --positions |"$w/expand"|cut -f1|sort >actual
 for p in b k n q r; do echo "${key}d7c8$p"; done |cmp - actual
 for p in b k q r;do
   j=$((j+1))
   src=$(awk -v k="${base}a8c8f2f3e8d7c6d7a7a6d7c8$p" '$1==k{print NR}' matrix/manifest)
   ln "matrix/black/$src.dag" "orders-black/$j.dag"
   printf '%s\t1\n' "${key}d7c8$p" >>blackchecks
 done
done <orders
"$v/verify" orders-white <whitechecks >order-white
"$v/verifybits" orders-white <whitechecks |cmp - order-white
"$w/verify-dag" orders-black <blackchecks >order-black
"$w/verify-dag-bits" orders-black <blackchecks |cmp - order-black
cat order-white order-black|awk '$2!=1 {exit 1} END{if(NR!=15)exit 1}'
echo '16.dxc8=N is the only White win after Kf3 in each of three move orders.'
