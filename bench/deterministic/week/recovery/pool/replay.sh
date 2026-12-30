#!/usr/bin/env bash
# Recheck every pilot certificate, including those for internal children.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
for pass in 2 3;do
    : >all
    : >summary
    for rank in {0..3}; do
        for policy in counter128 material128 bands128;do
            dir=$p/$pass.$rank.$policy
            (cd "$dir";sha256sum --quiet -c SHA256SUMS)
            gzip -dc "$dir/keys.gz" >keys
            "$w/check" --positions <keys >/dev/null
            zstd -dcq "$dir/proofs.zst" >trees
            : >sign
            if [[ -s trees ]];then
                "$w/check" <trees >sign
                "$w/bits" <trees |cmp - sign
            fi
            awk 'FILENAME==ARGV[1]{s[$1];next}$1 in s' keys sign |sort >parents
            sort "$dir/closed.sign" |cmp - parents
            read -r _ n a b c rows _ _ <"$dir/result"
            [[ $n == 128 && $a == 0 && $c == 0 && $b == "$(wc -l <parents)" && $rows == "$(wc -l <trees)" ]]
            cat parents >>all
            cat "$dir/result" >>summary
        done
    done
    awk -v p="$pass" '{t+=$2;d+=$4;c+=$5;r+=$6;ms+=$7}END{print p,t,d,c,r,ms}' summary
    cat all >>both
done
sort -u both >distinct
awk '($1 in s)&&s[$1]!=$2{exit 1}{s[$1]=$2}END{print length(s),"unique parent histories"}' distinct
