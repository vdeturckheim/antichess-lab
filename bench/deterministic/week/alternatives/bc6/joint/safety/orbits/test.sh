#!/usr/bin/env bash
# Replay two exact pairs, derived solely from the checked-in policy bytes.
set -euo pipefail
export LC_ALL=C POLICY_STATES=60000
unset POLICY_TARGETS
[[ $# == 3 ]] || { echo 'usage: test.sh BUNDLE_BIN ORBIT_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
tools=$(realpath "$2")
mkdir -- "$3"
cd "$3"
printf 'fixture\tthreshold\tsource\tstates\tchoices\treplies\tterminals\n' >counts.tsv
for n in 5 6;do
    bash "$d/../bundle/test.sh" "$tools/$n" "adverse$n"
done
# A retained descendant has only its own three visits and one action.
head -1 adverse5/roots >child
printf '\001' >single
POLICY_TARGETS=child "$tools/recode" adverse5/roots 4 black <adverse5/stream >out 2>trace
cmp single out
for v in mail bits;do
    "$base/$v" child black <out >stats
    grep -Fxq 'states 3 choices 1 white_moves 1 terminals 1' stats
done
if POLICY_TARGETS=adverse5/alone "$tools/recode" adverse5/roots 4 black <adverse5/stream >bad 2>err;then
    exit 1
fi
verify(){
    local input=$1
    local method=$2
    for v in bits mail;do
        "$bin/$v" "$f/roots" "${side[@]}" <"$input" >"$v.stats"
    done
    cmp mail.stats bits.stats
    awk -v fixture="$case" -v n="$n" -v s="$method" 'BEGIN{OFS="\t"}{print fixture,n,s,$2,$4,$6,$8}' mail.stats >>counts.tsv
}
for case in pair six;do
    f=$d/$case
    side=()
    if [[ $case == six ]];then side=(black);fi
    n=4
    bin=$base
    verify "$f/four.bin" original
    cp mail.stats before
    "$tools/recode" "$f/roots" 4 "${side[@]}" <"$f/four.bin" >identity 2>original
    cmp identity "$f/four.bin"
    for n in 5 6;do
        bin=$tools/$n
        "$tools/recode" "$f/roots" "$n" "${side[@]}" <"$f/four.bin" >shorter 2>trace
        verify shorter recoded
        cat before mail.stats >both
        cmp trace both
        direct=$f/five.bin
        if [[ $case == six && $n == 6 ]];then direct=$f/six.bin;fi
        verify "$direct" fresh
    done
    for invalid in '' 3 7 6x;do
        if "$tools/recode" "$f/roots" "$invalid" "${side[@]}" <identity >bad 2>err;then exit 1;fi
    done
    if "$tools/recode" "$f/roots" 6 "${side[@]}" </dev/null >bad 2>err;then exit 1;fi
    cp identity extra
    printf '\0' >>extra
    if "$tools/recode" "$f/roots" 6 "${side[@]}" <extra >bad 2>err;then exit 1;fi
done
cat counts.tsv
cmp counts.tsv "$d/counts.tsv"
