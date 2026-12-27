#!/usr/bin/env bash
# Run inside a disposable remote workspace. No writes to live scheduler state.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
flags=(-O3 -std=c++20 -ffp-contract=off)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
"${CXX:-g++}" "${flags[@]}" "$p/../rank.cpp" -o ref
"${CXX:-g++}" "${flags[@]}" "$p/rank-fast.cpp" -o fast
mkdir -p waves/1/focus waves/2/focus waves/3/focus waves/4/focus
: >spare
: >est
: >source
: >jitter
for ((i=1;i<=900;i++));do
    # Deliberately short rows trigger rehashes. Some FENs recur at different
    # keys to check first-occurrence and random sample consumption.
    key="x$((i%4))a$i"
    printf '%s\t8/8/8/8/8/8/8/8 %s - - %d %d\n' "$key" "$([[ $((i%2)) == 0 ]] && echo w || echo b)" "$((i%100))" "$i" >>source
    if ((i%11==0));then printf 'alias%d\t8/8/8/8/8/8/8/8 %s - - %d %d\n' "$i" "$([[ $((i%2)) == 0 ]] && echo w || echo b)" "$((i%100))" "$i" >>source;fi
    printf '%s %d %d 50 0\n' "$key" "$i" "$((i*3%829+1))" >>est
    if ((i%3==0));then printf '%s 12 91872 50 0\n' "$key" >>est;fi
    if ((i%7==0));then echo "$key" >>spare;fi
    if ((i%5<3));then printf '%s 123 456 50 0\n' "$key" >>"waves/$((i%4+1))/focus/job.score";fi
    case $((i%5)) in
        0) echo 0 ;;
        1) echo 0.12345678 ;;
        2) echo 1e-8 ;;
        *) echo 0.99999999 ;;
    esac >>jitter
done
compare(){
    ./ref "$@" >expected
    ./fast "$@" >actual
    cmp expected actual
}
for ((wave=5;wave<=16;wave++));do
    for width in 1 2 100;do
        compare "$width" "$wave" 31 est source jitter
        for policy in balanced parent white;do
            compare "$width" "$wave" 31 est source jitter waves spare "$policy"
        done
    done
done
: >empty
compare 7 8 4000 empty source jitter
compare 7 8 4000 est empty empty
compare 7 8 4 est source jitter waves spare
for bad in empty badnum missinglf badsource;do
    j=jitter
    s=source
    case $bad in
        empty) j=empty ;;
        badnum) echo nan >bad; j=bad ;;
        missinglf) printf 0.05 >bad; j=bad ;;
        badsource) printf 'malformed\n' >bad; s=bad ;;
    esac
    for bin in ref fast;do
        if ./"$bin" 2 7 99 est "$s" "$j" >out 2>err;then echo "unexpected success $bin $bad";exit 1;fi
        test ! -s out
    done
done
echo '147 ordered output comparisons and four paired rejection checks passed.'
