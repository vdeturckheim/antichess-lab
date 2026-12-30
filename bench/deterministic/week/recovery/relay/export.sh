#!/usr/bin/env bash
# Export timings, matching statistics and full certificates. No input paths.
set -euo pipefail
umask 077
export LC_ALL=C
w=$(realpath "$1")
wave=$(realpath "$2")
out=$(realpath -m "$3")
mkdir "$out"
cd "$wave"
[[ -s install.ok ]]
printf 'ask_ms\tmine_ms\tmatch_ms\tinstall_ms\n' >"$out/time.tsv"
paste ask.ok mine.ok match.ok install.ok >>"$out/time.tsv"
printf 'book\trows\tnodes\trequested_union\tmatches\tinteriors\tinterior_visits\tbytes\tlimited\n' >"$out/mining.tsv"
printf 'book\tgaps\tprefixes\twanted\tnew_paths\tknown\trejected\tbytes\tlimited\tinserted\n' >"$out/books.tsv"
while read -r name _;do
    [[ $name =~ ^[a-zA-Z0-9]+$ ]]
    awk -v k="$name" 'BEGIN{OFS="\t"} $1=="scan"{$1=k;print}' "$name.mine" >>"$out/mining.tsv"
done <sources
: >"$out/keys"
: >"$out/all"
while read -r name _;do
    [[ $name =~ ^[a-zA-Z0-9]+$ ]]
    n=0
    if [[ -s $name.install ]];then n=$(awk '{print $4}' "$name.install");fi
    awk -v name="$name" -v n="$n" 'BEGIN{OFS="\t"}
        $1=="ask"{g=$2;a=$3;w=$4}
        $1=="match"{print name,g,a,w,$2,$3,$4,$5,$6,n}' "$name.ask" "$name.match" >>"$out/books.tsv"
    awk -v k="$name" '$1~/^[IRP]$/{print k "\t" $0}' "$name.match" >>"$out/keys"
    zstd -qdc "$name.hits.zst" >>"$out/all"
done <targets
cd "$out"
"$w/check" <all >sign
"$w/bits" <all |cmp - sign
cut -f3-5 keys|cmp - sign
zstd -q -T1 -12 --rm all -o evidence.zst
zstd -q -T1 -12 --rm keys -o keys.zst
rm sign
