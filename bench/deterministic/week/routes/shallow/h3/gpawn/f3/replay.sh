#!/usr/bin/env bash
# Run two independent checkers and recompute both individual and joint missing histories.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
h=xc2c4b7b5c4b5d7d6d1a4b8c6b5c6g8h6a4a7a8a7h2h3
a=${h}c8h3h1h3a7a2a1a2
b=${h}a7a2a1a2c8h3h1h3
stem=d8a8a2a8e8d7h3h6d7c6h6d6c7d6a8f8h8f8g2g4g7g5
g=$a$stem
zstd -dc "$d/../trees.zst" |awk -F'\t' -v g="$g" '
    function child(k){return index($1,k)==1 && length($1)==length(k)+4}
    child(g)||child(g "f2f3f8h8")||child(g "f2f4g5f4")||child(g "f2f4g5f4g4g5f8d8")
' >imported
zstd -dc "$d/trees.zst" >new
[[ $(wc -l <imported) == 50 && $(wc -l <new) == 56 ]]
cat imported new |sort -k1,1 >master
[[ $(cut -f1 master |sort -u|wc -l) == 106 ]]
awk '$1=="kf2"' "$d/../checked.tsv" |cut -f2- >f4.sign
cp "$d/kf2.sign" f3.sign
expand(){
    "$w/check" --positions |"$w/expand"|cut -f1|sort
}
# All opponents of these six 15th-move histories and all continuations after 16.g5.
coverage(){
    local root=$1 legal=$2
    shift 2
    printf '%s\n' "$root"|expand >moves
    [[ $(wc -l <moves) == "$legal" ]]
    awk -v p="$root" 'index($1,p)==1 && length($1)==length(p)+4{print $1}' signs|sort >settled
    {
        cat settled
        for move in "$@";do printf '%s%s\n' "$root" "$move";done
    }|sort |cmp - moves
    printf '%s\t%s\t%s\t%s\n' "$root" "$(wc -l <settled)" "$legal" "$*" >>coverage
}
printf '%s\n' f8h8b2b4 f8h8f1h3 f8h8f3f4 h7h5g4h5 e7e5e1d1 e7e5e1f2 |sed "s/^/${g}f2f3/"|expand|expand >screen16
printf '%s\n' e1f2 g4g5 |sed "s/^/${g}f2f3f8h8f3f4g5f4/"|expand|expand >screen17
[[ $(wc -l <screen16) == 1357 && $(wc -l <screen17) == 608 ]]
cat screen16 screen17 |sort >screen
zstd -dc "$d/splits.csv.zst"|cut -d, -f1|cmp - screen
comm -23 <(cut -f1 new|sort) screen >outside
[[ ! -s outside ]]
dag(){
    local dir=$1 key=$2 src=$3
    mkdir "$dir"
    printf '%s\t1\n' "$key" >"$dir/manifest"
    sed "s/^$a/$order/" "../$dir.sign" >"$dir/claim"
    [[ $(wc -l <"$dir/claim") == 1 ]]
    cut -f1,2 "$dir/claim"|cmp - "$dir/manifest"
    zstd -dc "$src" >"$dir/1.dag"
    "$w/verify-dag" "$dir" <"$dir/manifest" |cmp - "$dir/claim"
    "$w/verify-dag-bits" "$dir" <"$dir/manifest" |cmp - "$dir/claim"
}
cutset(){
    local root=$1 name=$2
    shift 2
    "$w/join" "$root" /dev/null "$name.trees" "$name" "$@" >"$name.gaps" 2>"$name.stats"
    [[ ! -f "$name/1.dag" ]]
    awk -F'\t' '$2!="missing"{exit 1}{print $1}' "$name.gaps"|sort >"$name.keys"
    "$w/check" --positions <"$name.keys"|cmp - <(sort "$name.gaps"|cut -f1,3-)
}
inspect(){
    local order=$1 label=$2
    local key=$order$stem
    local x=${key}f2f3f8h8f3f4g5f4
    local y=${key}f2f4g5f4
    local first=${x}g4g5h8d8e1f2 second=${y}g4g5f8d8e1f2
    mkdir "$label"
    cd "$label"
    sed "s/^$a/$order/" ../master >merge
    "$w/check" <merge >array
    "$w/bits" <merge|cmp - array
    cut -f1 merge|cmp - <(cut -f1 array)
    # White has just moved at all 106 leaves. Black is to move and wins there.
    awk 'NF!=3 || $2!=1 || $3<1 || length($1)%8!=5{exit 1}END{if(NR!=106)exit 1}' array
    dag f3 "${x}e1f2" "$d/kf2.zst"
    dag f4 "${y}e1f2" "$d/../dag/kf2.zst"
    cat array f3/claim f4/claim >signs
    coverage "$key" 15 e1d1 f2f3 f2f4
    coverage "${key}f2f3f8h8" 14 b2b4 f1h3 f3f4
    coverage "${key}f2f3f8h8b2b4h8a8" 15
    coverage "${key}f2f3f8h8f1h3c6d7" 14
    coverage "$x" 15 g4g5
    coverage "${x}g4g5h8d8" 15 e1f2
    coverage "$y" 15 g4g5
    coverage "${y}g4g5f8d8" 15 e1f2
    awk -v p="${key}f2f3" 'index($1,p)==1' merge >short.trees
    awk -v p="${key}f2f4" 'index($1,p)==1' merge >direct.trees
    cp merge joint.trees
    cutset "${key}f2f3" short f3/manifest f3
    cutset "${key}f2f4" direct f4/manifest f4
    cutset "$key" joint f4/manifest f4 f3/manifest f3
    printf '%s\n' "$first"|cmp - short.keys
    printf '%s\n' "$second"|cmp - direct.keys
    printf '%s\n' "${key}e1d1" "$first"|sort|cmp - joint.keys
    cat short.keys direct.keys|"$w/check" --positions >shared
    # Keep the side, en passant and halfmove clock. Only the fullmove number differs.
    awk 'NF!=7 || $3!="b" || $4!="-" || $5!="-" || $6!=2 || $7!=18-NR {exit 1}
        NR==1{board=$2} $2!=board{exit 1} END{if(NR!=2)exit 1}' shared
    cat short.stats direct.stats joint.stats
    cat joint.gaps
    cd ..
}
if [[ ${PARALLEL:-0} == 1 ]];then
    inspect "$a" main & pid=$!
    inspect "$b" alternate
    wait "$pid"
else
    inspect "$a" main
    inspect "$b" alternate
fi
