#!/usr/bin/env bash
# Verify six safety policies and all finite wins. Keep open obligations
# separate in both the structural check and the report.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: replay.sh WEEK_BIN CHECKERS JOIN_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
forest=$(realpath "$2")
join=$(realpath "$3")
bc=$here/../..
mkdir "$4";cd "$4"
key=$(cat "$bc/anchor")a6c8d7c8g1h3f6e8
first=${key}h3g5
second=${first}e8f6g5h7
third=${second}f6h7h4h5
zstd -dc "$bc/wins.zst" |awk -F '\t' -v a="$first" -v b="$second" -v c="$third" '
    (index($1,a)==1&&length($1)==length(a)+4)||
    ($1==b "h8h7")||
    (index($1,c)==1&&length($1)==length(c)+4){print}' >trees
zstd -dc "$here/finite.zst" >>trees
for v in check bits;do "$bin/$v" <trees >"$v.tsv";done
cmp check.tsv bits.tsv
awk '$2!=1{exit 1}{print $1}END{if(NR!=84)exit 1}' check.tsv >finite
"$bin/check" --positions <finite |awk '$3!="w"{exit 1}END{if(NR!=84)exit 1}'
bash "$here/quick.sh" "$forest" new
# The joins count missing moves explicitly. Reaching a placeholder is
# a gap in the chosen strategy and never a successful proof.
bh=${third}f8h6h1h2h6d2c1d2
e5=${third}e6e5f3f4e5f4g2g3f4g3
for m in h1h4 d2e1 d2d1;do
    { grep -v "^$e5" finite;grep "^${e5}$m" finite;cat new/keys; } >"$m.verified"
    {
        printf '%s\n' "${bh}h8f8" "${bh}h8e8" "${bh}f7f6d2g5f6g5g2g4h8e8" "${bh}f7f6d2g5f6g5g2g4e6e5"
        printf '%s\n' "${e5}${m}f8h6"
        if [[ $m == h1h4 ]];then echo "${e5}${m}g3g2";else echo "${e5}${m}h7g5";fi
    } >"$m.open"
    [[ $(wc -l <"$m.verified") == 64 && $(wc -l <"$m.open") == 6 ]]
    cat "$m.verified" "$m.open" >"$m.coverage"
    for v in connect connectbits;do "$join/$v" "$key" <"$m.coverage" >"$m.$v";done
    cmp "$m.connect" "$m.connectbits"
    echo "$m conditional coverage, 64 verified and 6 unknown"
    cat "$m.connect"
done
