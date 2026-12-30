#!/usr/bin/env bash
# Verify the seven new histories, then replay the entire new parent certificates.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
bash "$p/../replay.sh" "$w" previous
r=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5h1h7h8h7c8e8h7h2e8e7h2f2
R12=${r}e7c7
R13=${R12}f2f1c7a7
Q0=${R13}f1c1a7f7c1b1f7g8b1a1g8f8a1g1
moves(){ echo "$1" | "$w/check" --positions |"$w/expand"|cut -f1|sort; }
dag(){
    local dir=$1 key=$2 expected=$3 side=$4
    printf '%s\t1\n' "$key" >manifest
    "$w/verify-dag" "$dir" <manifest >sign
    "$w/verify-dag-bits" "$dir" <manifest |cmp - sign
    cmp "$expected" sign
    awk -v k="$key" -v v="$side" '$1!=k||$2!=v||$3<1||$4<1{exit 1}END{if(NR!=1)exit 1}' sign
}
mkdir archive one
i=0
add(){
    local src=$1 key=$2 side=$3
    zstd -qdc "$src.zst" >one/1.dag
    dag one "$key" "$src.sign" "$side"
    i=$((i+1))
    mv one/1.dag "archive/$i.dag"
    cat manifest >>input
}
for m in a2a3 a2a4 b2b3 d2d3;do add "$p/../$m" "${Q0}${m}g5g4" -1;done
add "$p/../d4" "${Q0}d2d4" 1
for m in b2b4 e2e3 e2e4 f8e8 f8f1 f8f7 f8h8;do
    key="${Q0}${m}"
    echo "$key" >>new
    if [[ $m == b2b4 ]];then add "$p/$m" "${key}g5g4" -1
    else add "$p/$m" "$key" 1;fi
done
sort new |cmp - previous/open
add "$p/f1c1" "${R12}f2f1c7f7f1c1" -1
cat "$p/../short.tsv" "$p/ancestors.tsv" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1||$3<=0{exit 1}END{if(NR!=20)exit 1}' signs
for label in Q0 R13 R12;do
    root=${!label}
    "$w/join" "$root" input trees "$label" input archive >"$label.gaps"
    [[ ! -s "$label.gaps" ]]
    side=1
    if [[ $label == Q0 ]];then side=-1;fi
    dag "$label" "$root" "$p/$label.sign" "$side"
    printf '%s verified\t' "$label";cut -f2- sign
done
for m in e7g5 e7f7;do add "$p/$m" "${r}$m" 1;done
printf '%s\n' "${r}e7g5" "${r}e7f7" "${r}e7f8" "$R12" |sort |cmp - <(moves "$r")
echo "All seven remaining move-17 histories lose. After 11.Qxe7 Rxf2 only 12.Qxf8 remains outside these Black wins."
