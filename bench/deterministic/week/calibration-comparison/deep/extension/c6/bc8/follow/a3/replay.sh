#!/usr/bin/env bash
# Check the original prefix of each strategy. No tablebase queries.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: replay.sh WEEK_BIN CHECKERS JOIN_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
tools=$(realpath "$2")
join=$(realpath "$3")
mkdir "$4";cd "$4"
root=$(bash "$here/start.sh")
zstd -dc "$here/finite.zst" >finite
for t in check bits;do "$bin/$t" <finite >"$t.tsv";done
cmp check.tsv bits.tsv
awk '$2!=1{exit 1}{print $1}END{if(NR!=47)exit 1}' check.tsv >verified
"$bin/check" --positions <verified |awk '$3!="w"{exit 1}END{if(NR!=47)exit 1}'
bash "$here/keys.sh" >keys
while read -r tag key;do
    zstd -dc "$here/$tag.zst" >"$tag.moves"
    for t in mail bits;do
        "$tools/$t" "$key" <"$tag.moves" >"$tag.$t"
        cmp "$tag.$t" "$here/$tag.stats"
    done
    echo "$key" >>verified
    printf '%s ' "$tag"
    cat "$tag.mail"
done <keys
[[ $(wc -l <verified) == 52 ]]
for t in connect connectbits;do "$join/$t" "$root" <verified >"$t.stats";done
cmp connect.stats connectbits.stats
cat connect.stats
