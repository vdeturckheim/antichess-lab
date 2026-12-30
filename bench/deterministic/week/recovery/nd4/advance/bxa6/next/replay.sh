#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$d/../../../../../../../.." && pwd)}
mkdir "$2"
cd "$2"
cc=("${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$repo/bench/hard-search")
"${cc[@]}" "$d/verify.cpp" -o mailbox
"${cc[@]}" -DBIT_CHECK "$d/verify.cpp" -o bits
"${cc[@]}" "$d/examples.cpp" -o test-mail
"${cc[@]}" -DBIT_CHECK "$d/examples.cpp" -o test-bits
./test-mail
./test-bits
root=xc2c4b8c6d2d4c6d4d1d4g7g5d4a7a8a7c1g5a7a2
first=${root}a1a2b7b5c4b5c8a6g5e7g8e7b5a6
printf '%s\n' "$first" "${root}a1a2b7b5g5e7g8e7c4b5c8a6b5a6" \
  "${root}g5e7g8e7a1a2b7b5c4b5c8a6b5a6" >heads
zstd -qdc "$d/black.zst" >tree
while read -r prefix;do
    awk -v r="$first" -v p="$prefix" 'index($1,r)!=1{exit 1}
        {print p substr($0,length(r)+1)}' tree >>all.tsv
    for m in g1h3 g1f3;do
        for v in mailbox bits;do
            "./$v" "${prefix}f7f6$m" <"$d/$m.moves" >>"$v.results"
        done
    done
done <heads
cmp mailbox.results bits.results
cmp mailbox.results "$d/sign.tsv"
"$w/check" <all.tsv >sign
"$w/bits" <all.tsv|cmp - sign
awk '$2!=1{exit 1}END{if(NR!=126)exit 1}' sign
cut -f1 sign|sort -u >wins
[[ $(wc -l <wins) == 126 ]]
while read -r prefix;do
    for move in f7f6 f8h6 h8g8;do
        k=$prefix$move
        echo "$k" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
        [[ $(wc -l <legal) == 22 ]]
        n=$(comm -12 legal wins|wc -l)
        case $move in f7f6) expected=10;; f8h6) expected=15;; h8g8) expected=17;; esac
        [[ $n == "$expected" ]]
        if [[ $move == f7f6 ]];then
            for m in g1h3 g1f3;do
                grep -Fxq "$k$m" legal
                if grep -Fxq "$k$m" wins;then exit 1;fi
            done
        fi
        echo "$k $n" >>counts
        comm -23 legal wins >>outside
    done
done <heads
# Reject a missing leaf byte and an invalid claim of immediate non-loss.
head -c -1 "$d/g1h3.moves" >short
printf '\377' >fake
for v in mailbox bits;do
    for t in short fake;do
        if "./$v" "${first}f7f6g1h3" <"$t" 2>/dev/null;then exit 1;fi
    done
done
cat mailbox.results counts
