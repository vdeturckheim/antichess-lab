#!/usr/bin/env bash
# The target is a partial strategy. A status of zero is never accepted as proof.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
proofs=$(realpath "${2:-$d/proofs.tsv.gz}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
check(){
    "$b/check" <"$1" >"$1.signs"
    "$b/bits" <"$1" |cmp - "$1.signs"
}
moves(){
    "$b/check" --positions | "$b/expand" | cut -f1 |sort
}
# Check actual child signs against legal replies at this exact history.
cover(){
    local k="$1" rows="${5:-direct.signs}"
    moves <<<"$k" >children
    awk -v k="$k" -v total="$2" -v wins="$3" -v losses="$4" '
        NR==FNR{sign[$1]=$2;next}
        {n++;if(sign[$1]==1)w++;if(sign[$1]==-1)l++}
        END{print k,n,w+0,l+0,n-w-l
            exit n!=total || w!=wins || l!=losses}' "$rows" children
}
gzip -dc "$proofs" >direct
check direct
awk '$6!=0 {print $5"\t"$6}' "$d/trials.tsv" |sort >expected
cut -f1,2 direct.signs |cmp - expected

r=xc2c4b8c6b2b4c6b4d1c2
a=${r}b4a2
q=${a}c2h7h8h7a1a2h7h2
h=${q}h1h2
f=${h}f7f6a2a7a8a7g1f3
pivot=${f}a7a3b1a3b7b5c4b5
[[ $(moves <<<"xc2c4b8c6b2b4") == xc2c4b8c6b2b4c6b4 ]]
printf '%s\n' "${r}b4a2" "${r}b4c2" | cmp - <(moves <<<"$r")
printf '%s\n' "${a}a1a2" "${a}c2a2" "${a}c2h7" | cmp - <(moves <<<"$a")
[[ $(moves <<<"${a}c2h7h8h7") == "${a}c2h7h8h7a1a2" ]]
[[ $(moves <<<"${a}c2h7h8h7a1a2") == "$q" ]]
echo 'History legal mover-wins mover-losses unknown'
cover "$r" 2 1 0
cover "${a}c2a2" 19 0 7
cover "${a}a1a2" 19 11 0
cover "${a}c2h7" 2 1 0
cover "${q}a2a7" 3 1 0
cover "$h" 17 12 0
cover "$f" 20 18 0
cover "${f}a7a3b1a3" 13 12 0
cover "${f}b7b5c4b5" 21 20 0
cover "$pivot" 13 12 0
cover "${pivot}c8a6b5a6" 14 13 0
cover "${pivot}c8a6b5a6d8a8" 25 7 0
cover "${pivot}c8a6b5a6d8a8f3g5" 3 1 0
reply=${pivot}c8a6b5a6d8a8f3g5a8g2
printf '%s\n' "${reply}f1g2" "${reply}h2g2" |cmp - <(moves <<<"$reply")
cover "${reply}h2g2" 1 0 1
# Verify the exact missing replies along the selected ...f6 route, as well
# as the totals above. This asserts a sufficient frontier, never a verdict.
missing(){
    local key="$1"
    shift
    moves <<<"$key" >legal
    awk -v p="$key" '$2==1 && index($1,p)==1 && length($1)==length(p)+4 {print $1}' \
        direct.signs |sort >have
    printf '%s\n' "$@" |sed "s/^/$key/" |sort |cmp - <(comm -23 legal have)
}
missing "$h" a7a6 b7b5 c7c6 f7f6 g8h6
[[ $(moves <<<"${h}f7f6a2a7") == "${h}f7f6a2a7a8a7" ]]
missing "$f" a7a3 b7b5
missing "${f}a7a3b1a3" b7b5
missing "${f}b7b5c4b5" a7a3
echo "${a}c2a2" >parent
"$b/combine" parent direct >composed
check composed
awk '$2!=1 || $3!=723{exit 1} END{if(NR!=1)exit 1}' composed.signs

# Transport only complete wins. A matching position is just a candidate.
# Recheck each copied certificate with both validators at its full new history.
bash "$d/crossings.sh" "$b" "$t/orders"
# A second route lets one future Qa8 proof answer ...f6 after either
# opening capture. Verify the three compulsory Black replies on that route.
alt=${a}a1a2f7f6a2a7
[[ $(moves <<<"$alt") == "${alt}a8a7" ]]
[[ $(moves <<<"${alt}a8a7c2h7") == "${alt}a8a7c2h7h8h7" ]]
[[ $(moves <<<"${alt}a8a7c2h7h8h7g1f3") == "${alt}a8a7c2h7h8h7g1f3h7h2" ]]
"$b/check" --positions <orders/step9 |awk -v p="$f" '
    {state[$1]=$2 FS $3 FS $4 FS $5}
    END{for(k in state)if(state[k]==state[p])print k}' |sort >early
[[ $(wc -l <early) == 5 ]]
grep -Fxq "${alt}a8a7c2h7h8h7g1f3h7h2h1h2" early
awk -v p="$f" 'NR==FNR{a[++n]=$1;next}
    index($1,p)==1 && length($1)<=length(p)+12 {
        for(i=1;i<=n;i++)print a[i] substr($0,length(p)+1)
    }' early direct >early.proofs
check early.proofs
awk '$2!=1{exit 1} END{if(NR!=250)exit 1}' early.proofs.signs
echo "5 histories after White move 8. All 250 early siblings replayed."
[[ $(wc -l <orders/step13) == 34 ]]
[[ $(cut -f2 orders/positions |cut -d' ' -f1-4 |sort -u |wc -l) == 1 ]]
awk -v n="${#a}" '{
        branch[substr($1,n+1,8)]++
        clock[$6]++
    }
    END{exit branch["a1a2b7b5"]!=17 || branch["a1a2f7f6"]!=6 ||
        branch["c2h7h8h7"]!=11 || clock[0]!=25 || clock[1]!=9}' orders/positions
grep -Fxq "$pivot" orders/step13
grep -Fxq "${f}b7b5c4b5a7a3b1a3" orders/step13
sed 's/$/c8a6/' orders/step13 |moves |cmp - <(sed 's/$/c8a6b5a6/' orders/step13)
transport(){
    awk -F'\t' -v p="$pivot" 'NR==FNR{path[++n]=$1;next}
        index($1,p)==1{
            for(i=1;i<=n;i++) print path[i] substr($0,length(p)+1)
        }' orders/step13 "$1"
}
transport direct >ports
check ports
transport direct.signs |cmp - ports.signs
[[ $(wc -l <ports.signs) == 1156 ]]
# The reply counts below concern only White wins after Black's moves 10–12.
awk -v n="${#pivot}" 'length($1)<=n+20 && (length($1)-n)%8==4' ports.signs >ports.white
[[ $(wc -l <ports.white) == 884 ]]
# Every move order reaches the same unclosed 11...Qa8 if White chooses
# 11.bxa6. Generate the list of legal siblings independently for all paths.
for suffix in '' c8a6b5a6 c8a6b5a6d8a8f3g5;do
    sed "s/$/$suffix/" orders/step13 |moves >legal
    case $suffix in
        '') missing='c8a6'; count=12 ;;
        c8a6b5a6) missing='d8a8'; count=13 ;;
        *) missing='f6g5|a8g2'; count=1 ;;
    esac
    awk -v m="$missing" -v count="$count" '
        NR==FNR{if($2!=1)exit 1;solved[$1]=1;next}
        {move=substr($1,length($1)-3);ok=$1 in solved
         if ((move~("^("m")$"))==ok)exit 1
         v+=ok}
        END{if(v!=count*34)exit 1}' ports.white legal
done
echo "34 histories. 884 White and 272 Black wins replayed, including the originals. Partial strategy."
