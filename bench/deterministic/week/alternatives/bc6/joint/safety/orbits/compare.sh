#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C POLICY_STATES=10000000
unset POLICY_TARGETS
[[ $# == 3 ]] || { echo 'usage: compare.sh BUNDLE_BIN ORBIT_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
tools=$(realpath "$2")
mkdir -- "$3"
cd "$3"
cp "$d/../key" roots
zstd -qdc "$d/../black.zst" >4.bin
printf 'pieces\ttask\tseconds\tpeak_KiB\n' >times.tsv
printf 'pieces\tstates\tchoices\twhite_moves\tterminals\tcompressed_bytes\n' >sizes.tsv
for n in 4 5 6;do
    if [[ $n == 4 ]];then
        bin=$base
    else
        bin=$tools/$n
        /usr/bin/time -f "$n\trecode\t%e\t%M" -ao times.tsv "$tools/recode" roots "$n" black <4.bin >"$n.bin" 2>"$n.trace"
    fi
    zstd -q -T1 -3 -c "$n.bin" >"$n.zst"
    for v in bits mail;do
        /usr/bin/time -f "$n\t$v\t%e\t%M" -ao times.tsv "$bin/$v" roots black <"$n.bin" >"$n.$v"
    done
    cmp "$n.mail" "$n.bits"
    if [[ $n == 4 ]];then
        cmp "$n.mail" "$d/../black.stats"
    else
        cat 4.mail "$n.mail" >expected
        cmp expected "$n.trace"
    fi
    awk -v n="$n" -v size="$(wc -c <"$n.zst")" 'BEGIN{OFS="\t"}{print n,$2,$4,$6,$8,size}' "$n.mail" >>sizes.tsv
done
cat sizes.tsv times.tsv
