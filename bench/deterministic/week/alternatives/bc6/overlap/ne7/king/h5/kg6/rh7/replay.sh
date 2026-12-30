#!/usr/bin/env bash
# Verify every branch to a six-man WDL lookup. Both programs use the same tables.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: WDL=... bash replay.sh NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?Set WDL to absolute antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
h=$(realpath "$d/../..")
week=$(realpath "$d/../../../../../../../..")
repo=$(realpath "$week/../../..")
mkdir -- "$1"
out=$(realpath "$1")
lib=${GUIDE_LIB:-}
if [[ -z $lib ]];then
    cargo build --locked --release -j1 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$out/target"
    lib=$out/target/release/libleaf_guide.a
fi
lib=$(realpath "$lib")
cd "$out"
for name in emit check;do
    "${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/$name.cpp" "$lib" -ldl -pthread -o "$name"
done
zstd -qdc "$d/paths.zst" >paths
zstd -qdc "$d/omissions.zst" >thin
h5=$(cat "$h/root")
swap(){
    sed 's/b7b5c4b5c8a6b5a6c7c5d2c3/c7c5d2c3b7b5c4b5c8a6b5a6/'
}
exchange(){
    sed 's/g5e3f2e3/g5g3f2g3/'
}
moves(){
    ./emit --moves "$1"|sort >bit.moves
    ./check --moves "$1"|sort|cmp - bit.moves
    cat bit.moves
}
verify(){
    ./emit "$1" <"$2" >expanded 2>bit
    cmp expanded "$2"
    ./check "$1" <"$2" >mail
    cmp bit mail
}
[[ $(wc -l <paths) == 881 && $(wc -l <thin) == 341 ]]
[[ $h5 != "$(swap <<<"$h5")" ]]
for entry in "$h5" "$(swap <<<"$h5")";do
    k=${entry}g3g4h5g4h2h3g4h3h1h3
    root=${k}f7g6
    if [[ $entry == "$h5" ]];then
        cp paths canonical
        if ./emit "$root" <thin >result 2>err;then exit 1;fi
        cmp "$d/missing" err
        if ./check "$root" <thin >result 2>/dev/null;then exit 1;fi
        head -n-1 paths >truncated
        if ./check "$root" <truncated >result 2>/dev/null;then exit 1;fi
    else
        swap <paths >canonical
    fi
    verify "$root" canonical
    cmp "$d/result" mail
    echo "$root"
    cat mail
    # Additional cross-check after the other queen capture and f-pawn recapture.
    exchange <canonical >alternative
    alt=$(exchange <<<"$root")
    [[ $alt != "$root" ]]
    verify "$alt" alternative
    cmp "$d/result" mail
    echo "$alt"
    cat mail
    moves "${entry%????}" >choices
    [[ $(wc -l <choices) == 12 ]]
    grep -vE 'f7e6$|h7h5$' choices|sed -E 's/^.*(.{4})$/\1/'|sort|cmp - "$d/remaining"
    moves "${entry}g3g4"|cmp - <(echo "${entry}g3g4h5g4")
    moves "${entry}g3g4h5g4h2h3"|cmp - <(echo "${entry}g3g4h5g4h2h3g4h3")
    # Count existing certificates by their exact keys. The optional legacy
    # replay below checks the five older streams on these histories.
    moves "$k" >legal28
    [[ $(wc -l <legal28) == 10 ]]
    head -5 "$h/sign.tsv" |cut -f1,2 >five
    if [[ $entry != "$h5" ]];then swap <five >x;mv x five;fi
    grep -Fxq "$(printf '%s\t1' "${entry%????}f7e6")" five
    { tail -n+2 five|cut -f1
      for dir in g4 kf6/reunion kf8 kg7 kg8;do
          awk -v k="$k" 'index($1,k)==1&&$2==1{print $1}' "$h/$dir/sign.tsv"
      done
      echo "$root"
    }|sort|cmp - legal28
    moves "${root}h3h7" | cmp - <(echo "${root}h3h7g6h7")
    moves "${root}h3h7g6h7b8c7" >legal30
    cut -c1-242 canonical |sort -u|cmp - legal30
    awk '{print substr($1,239,8)}' canonical |sort|uniq -c|awk '{print $2,$1}'|cmp - "$d/branches"
done
if [[ -n ${WHITE_DAG_BIN:-} ]];then
    head -5 "$h/sign.tsv" >first
    swap <first >second
    cat first second >common
    exchange <common >other
    cat common other >expected
    cut -f1,2 expected >manifest
    for i in {1..5};do
        zstd -qdc "$h/$i.dag.zst" >"$i.dag"
        for j in 5 10 15;do ln "$i.dag" "$((i+j)).dag";done
    done
    for v in verify verifybits;do
        "$WHITE_DAG_BIN/$v" . <manifest >"$v"
        cmp expected "$v"
    done
fi
