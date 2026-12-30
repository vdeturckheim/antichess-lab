#!/usr/bin/env bash
# Verify the longer Black witnesses in three different capture orders.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
r=xc2c4b7b5c4b5d7d6f2f4g7g5f4g5b8c6b5c6e7e6e1f2d8g5d1c2g5d2c1d2a7a6c2h7h8h7d2h6h7h6g1h3h6h3g2h3g8f6e2e4f6e4f1a6e4f2a6c8
first=${r}f2h1c8e6a8a2a1a2f7e6
inspect(){
    local n=$1 base=$2
    mkdir "$n"
    cd "$n"
    echo "$base"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
    [[ $(wc -l <legal) == 13 ]]
    zstd -dc "$d/trees.zst"|awk -F'\t' -v k="$first" 'index($1,k)==1 && length($1)==length(k)+4'|sed "s/^$first/$base/" >small
    "$w/check" <small >verified
    "$w/bits" <small|cmp - verified
    awk '$2!=1{exit 1}END{if(NR!=3)exit 1}' verified
    cut -f1 verified >won
    for m in a2a5 b1c3;do
        mkdir "$m"
        sed "s/^$first/$base/" "$d/$m.sign" >"$m/expected"
        printf '%s\t1\n' "$base$m" >"$m/manifest"
        cut -f1,2 "$m/expected"|cmp - "$m/manifest"
        zstd -dc "$d/$m.zst" >"$m/1.dag"
        "$w/verify-dag" "$m" <"$m/manifest"|cmp - "$m/expected"
        "$w/verify-dag-bits" "$m" <"$m/manifest"|cmp - "$m/expected"
        echo "$base$m" >>won
    done
    { cat won;printf '%s\n' a2a1 a2a3 a2a4 b1a3 b1d2 b2b3 b2b4 h3h4|sed "s/^/$base/"; } |sort |cmp - legal
    echo "$n 5/13"
    cd ..
}
inspect first "$first" & p=$!
inspect second "${r}a8a2c8e6f2h1a1a2f7e6" & q=$!
inspect third "${r}a8a2a1a2f2h1c8e6f7e6"
wait "$p"
wait "$q"
