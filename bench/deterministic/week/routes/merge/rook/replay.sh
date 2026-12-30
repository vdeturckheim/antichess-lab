#!/usr/bin/env bash
# Compare full-history replay at the original and transposed positions.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WHITE_DAG_TOOLS WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../..")
u=$(realpath "$1")
w=$(realpath "$2")
mkdir -- "$3"
cd "$3"
p=$repo/bench/deterministic/week/recovery/strike/ten-g3/pilot
g++ -O3 -std=c++23 -I"$repo" "$p/ranks.cpp" -o ranks
root=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3e2f3b8c6b5c6d8c8f1a6c8a6h2h8a6a2h8g8a2b1
a=${root}a1a7
f=${root}g8f8
kids(){ echo "$1"|"$w/check" --positions|"$w/expand"|cut -f1|sort; }
kids "$a" |cmp - <(printf '%s\n' "$a"{a8a7,b1b2,b1c1})
kids "$f" |cmp - <(printf '%s\n' "$f"{b1a1,b1b2,b1c1,e8f8})
check(){
    local dir=$1 key=$2 sign=$3
    printf '%s\t1\n' "$key" >"$dir/manifest"
    "$u/verify" "$dir" <"$dir/manifest" >"$dir/checked"
    "$u/verifybits" "$dir" <"$dir/manifest"|cmp - "$dir/checked"
    awk -v k="$key" -v s="$sign" '$1!=k || $2!=s || NF!=6 {exit 1}END{if(NR!=1)exit 1}' "$dir/checked"
}
item(){
    local id=$1 k=$2 sign=$3
    echo "$k" |cmp - "$d/data/$id.key"
    mkdir "$id"
    zstd -qdc "$d/data/$id.zst" |./ranks decode white "$k" >"$id/1.dag" 2>"$id/pack"
    cmp "$d/data/$id.pack" "$id/pack"
    check "$id" "$k" "$sign"
    cmp "$d/data/$id.sig" "$id/checked"
}
item 36 "${a}b1c1a7a8" -1
item 37 "${a}b1c1g8f8" -1
item 38 "${f}e8f8a1a7" -1
item b2 "${a}b1b2" 1
item a1 "${f}b1a1" 1
alt=${f}b1c1a1a7
cmp <(echo "$alt"|"$w/check" --positions|cut -f2-) <(cut -f1 37/checked |"$w/check" --positions|cut -f2-)
mkdir transposed
ln 37/1.dag transposed/1.dag
check transposed "$alt" -1
cut -f2- transposed/checked |cmp - <(cut -f2- 37/checked)
prepend(){
    local dir=$1 key=$2 move=$3 piece=$4
    mkdir "$dir"
    { echo "$move";cat "$piece/1.dag"; } >"$dir/1.dag"
    check "$dir" "$key" 1
}
prepend queenA "${a}b1c1" a7a8 36
prepend queenF "${f}b1c1" a1a7 transposed
prepend kingF "${f}e8f8" a1a7 38
cat b2/checked queenA/checked a1/checked queenF/checked kingF/checked >parents
cut -f1 parents|sort >accepted
comm -23 <({ kids "$a";kids "$f"; }|sort) accepted >pending
printf '%s\n' "${a}a8a7" "${f}b1b2" |cmp - pending
cat parents
