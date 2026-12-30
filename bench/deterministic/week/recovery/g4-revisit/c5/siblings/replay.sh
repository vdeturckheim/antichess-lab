#!/usr/bin/env bash
set -eu -o pipefail
export LC_ALL=C
[[ $# == 2 ]]
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
(cd "$d" && sha256sum --quiet -c SHA256SUMS)
mkdir "$2"
cd "$2"
zstd -qdc "$d/black.zst" >trees
"$w/check" <trees >verified
"$w/bits" <trees |cmp - verified
awk '$2!=1{exit 1}END{if(NR!=12)exit 1}' verified
cut -f1 verified |sort -u >wins
awk '$9==0{print $3}' "$d/runs.tsv" |sort |cmp - wins
awk '{print $3}' "$d/runs.tsv" |sort >all
: >other
for route in b d;do
    case "$route" in
        b) n=1; expected=4;;
        d) n=2; expected=8;;
    esac
    read -r king _ < <(sed -n "${n}p" "$d/../roots")
    [[ $king == *d2c3 ]]
    prefix=${king%d2c3}
    echo "$prefix" |"$w/check" --positions |"$w/expand"|cut -f1|sort >"$route.legal"
    [[ $(wc -l <"$route.legal") == 21 ]]
    grep -Fvx "$king" "$route.legal" >>other
    comm -12 "$route.legal" wins >"$route.wins"
    [[ $(wc -l <"$route.wins") == "$expected" ]]
    echo "$route verified sibling losses $expected/20"
done
sort other |cmp - all
