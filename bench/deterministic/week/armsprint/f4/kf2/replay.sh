#!/usr/bin/env bash
# Offline verification and exact legal coverage of the selected branches.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
h=xc2c4b7b5c4b5d7d6f2f4g7g5f4g5b8c6b5c6e7e6e1f2d8g5d1c2g5d2c1d2a7a6c2h7h8h7d2h6
g=${h}h7h6g1h3h6h3g2h3
q=${g}c8b7c6b7
k=${q}f8h6b7a8k
n=${g}g8f6
b=${n}e2e4f6e4f1a6
r=${b}e4f2a6c8
zstd -dc "$d/trees.zst" >trees
cut -f1 trees|sort -cu
[[ $(wc -l <trees) == 815 ]]
"$w/check" <trees >array
"$w/bits" <trees|cmp - array
cmp "$d/trees.sign" array
cut -f1 trees|cmp - <(cut -f1 array)
zstd -dc "$d/split.csv.zst" |cut -d, -f1|sort -u >trials
comm -23 <(cut -f1 array) trials >outside
[[ ! -s outside ]]
mkdir dag
printf '%s\t1\n' "${r}f2h3c8e6" >dag/manifest
zstd -dc "$d/bxe6.zst" >dag/1.dag
"$v/verify" dag <dag/manifest |cmp - "$d/bxe6.sign"
"$v/verifybits" dag <dag/manifest |cmp - "$d/bxe6.sign"
printf '%s\t-1\n' "${r}f2h3c8e6"|cmp - <(cut -f1,2 "$d/bxe6.sign")
expand(){
    echo "$1"|"$w/check" --positions|"$w/expand"|cut -f1|sort
}
expect(){
    local root=$1
    shift
    printf '%s\n' "$@"|sed "s/^/$root/"|sort |cmp - <(expand "$root")
}
# The candidate branches are Black moves. One certified White response
# rules out a Black strategy choosing that move.
exclude(){
    local root=$1 total=$2
    shift 2
    expand "$root" >legal
    [[ $(wc -l <legal) == "$total" ]]
    :>forbidden
    for m in "$@";do
        grep -Fqx "$root$m" legal
        echo "$root$m" >>forbidden
        awk -v k="$root$m" 'length($1)==length(k)+4 && index($1,k)==1 && $2==-1{found=1}END{exit !found}' array "$d/bxe6.sign"
    done
    comm -23 legal <(sort forbidden) >rest
    printf '%s\t%s\t%s\n' "$root" "$total" "$(paste -sd, forbidden)" >>excluded
}
coverage(){
    local root=$1 total=$2
    shift 2
    expand "$root" >legal
    [[ $(wc -l <legal) == "$total" ]]
    awk -v k="$root" 'index($1,k)==1 && $2==1' array|cut -f1|comm -12 legal - >hits
    comm -23 legal hits|cmp - <(printf '%s\n' "$@"|sed "s/^/$root/"|sort)
    printf '%s\t%s\t%s\t%s\n' "$root" "$(wc -l <hits)" "$total" "$*" >>coverage
}
exclude "$h" 3 f8h6 g8h6
expect "${h}h7h6g1h3" h6h3
expect "${h}h7h6g1h3h6h3" g2h3
exclude "$g" 18 a8b8 d6d5 f8e7 f8g7 f8h6 g8e7
coverage "$n" 18 e2e4
expect "${n}e2e4" f6e4
expect "${n}e2e4f6e4" f1a6
exclude "$b" 3 a8a6 c8a6
expect "${b}e4f2" a6c8
exclude "$r" 4 a8c8 f2h3
expect "${r}f2h1" c8e6
exclude "${r}f2h1c8e6" 2 f7e6
coverage "${r}f2h1c8e6a8a2" 3 a1a2 e6f7
expect "${g}c8b7" c6b7
coverage "${q}a8c8" 5 b7c8n
coverage "${k}e6e5" 21 b1d2 e2e3 f2e1 f2e3
expect "${k}h6d2" b1d2
coverage "${k}h6d2b1d2c7c5" 27 b2b3 b2b4 d2b1 d2b3 d2f3
coverage "${k}h6d2b1d2e6e5" 27 d2b1
exclude "${k}h6d2b1d2e6e5d2b1" 14 g8f6
# Compare both concrete paths reaching the Rxa2 gap. This transfers no result.
printf '%s\n' "${r}a8a2a1a2f2h1c8e6" "${r}f2h1c8e6a8a2a1a2" |"$w/check" --positions >twin
[[ $(cut -f2 twin|sort -u|wc -l) == 1 && $(wc -l <twin) == 2 ]]
cat coverage
