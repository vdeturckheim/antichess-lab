#!/usr/bin/env bash
# Replay the complete history with both independent engines. Do no search.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
v=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2d2d3
r=${v}b2e2g1e2
[[ $(cat "$d/position") == "$r" ]]
s=${r}b7b5c4b5
u=${s}c8a6b5a6
f=${s}g8f6b5b6c7b6g2g4f6g4
h=${s}g8h6b5b6c7b6g2g4h6g4
moves(){ "$b/check" --positions | "$b/expand" | cut -f1 | sort; }
only(){
    local k="$1"
    shift
    printf '%s\n' "$@" | sed "s/^/$k/" | sort | cmp - <(moves <<<"$k")
}
check(){
    "$b/check" <"$1" >"$1.signs"
    "$b/bits" <"$1" | cmp - "$1.signs"
}
only "$v" b2b1 b2e2
only "${v}b2e2" e1e2 f1e2 g1e2
only "${r}b7b5" c4b5
only "${s}c8a6" b5a6
gzip -dc "$d/../sweep.tsv.gz" | grep "^${v}b2b1[[:space:]]" >rook
check rook
awk 'NR!=1 || $2!=1 || $3!=455{exit 1} END{if(NR!=1)exit 1}' rook.signs
printf '%s\n' "$f" "$h" | "$b/check" --positions | cut -f2 | sort -u >fen
[[ $(wc -l <fen) == 1 ]]
gzip -dc "$d/seeds.tsv.gz" >seed
check seed
sed -n "s/^$f/$h/p" seed >copy
[[ -s copy ]]
check copy
cat seed copy | awk '!seen[$1]++' | sort >joined
"$b/book" db add <joined
cat "$d/plan" <(sed -n "s/^$f/$h/p" "$d/plan") | sort -u >plan
bad=$(cat "$d/repeated")
# Remove the White move permitting the repetition, including its descendants.
awk -v k="${bad%????}" 'index($1,k)!=1{print $1,0}' plan >graph
PRIOR_GRAPH=$PWD/graph REPAIR_EXPORT=1 "$b/repair" db "$r" white 0 1 16 1 result
awk '$3!=0 || $4!=0 || $5!=0 || $6<=0 {exit 1}' result/report
check result/internal.tsv
if "$b/check" --positions <"$d/repeated" >reject 2>reason; then exit 1; fi
grep -q 'prefix repetition' reason
p=${r}h7h5g2g4h5g4f1h3h8h3f2f3h3h2h1h2g4f3b1a3f3e2e1e2
awk -v p="$p" 'index($1,p)==1' graph >subgraph
PRIOR_GRAPH=$PWD/subgraph REPAIR_EXPORT=1 "$b/repair" db "$p" white 0 1 16 1 side
check side/internal.tsv
awk -v p="${p}c7c5" 'index($1,p)==1' graph >c5graph
PRIOR_GRAPH=$PWD/c5graph "$b/repair" db "${p}c7c5" white 0 1 16 1 c5
check c5/win.tsv
awk 'NR!=1||$2!=1||$3!=205167{exit 1} END{if(NR!=1)exit 1}' c5/win.tsv.signs
cat seed.signs copy.signs c5/win.tsv.signs result/internal.tsv.signs side/internal.tsv.signs | awk '$2==1{print $1}' | sort -u >white
# Each Black reply from 9.g4 to 14.Kxe2 must either be in
# the continuation or have a complete, independently checked witness.
q=${r}h7h5
for pair in g2g4h5g4 f1h3h8h3 f2f3h3h2 h1h2g4f3 b1a3f3e2; do
    q=$q${pair:0:4}
    moves <<<"$q" >choices
    q=$q${pair:4:4}
    comm -23 choices white | cmp - <(echo "$q")
done
[[ ${q}e1e2 == "$p" ]]
printf '%s\n' "$r" "$s" "$u" | moves >first
gzip -dc "$d/scores.tsv.gz" | awk '$1=="g1"{print $2}' | sort | cmp - first
moves <<<"$p" >>first
sort -o first first
comm -12 first white >covered
comm -23 first white >open
cat joined c5/win.tsv result/internal.tsv side/internal.tsv | awk 'NR==FNR{a[$1]=1;next} ($1 in a) && !seen[$1]++' covered - | sort >proof
check proof
cut -f1 proof.signs | cmp - covered
[[ $(wc -l <proof.signs) == 35 ]]
awk '$2!=1{exit 1} {s+=$3} END{if(s!=260458)exit 1}' proof.signs
grep "^$p" open | cmp - <(echo "${p}c7c6")
sort result/gaps >gaps
cat result/report
wc -l seed.signs copy.signs result/internal.tsv.signs proof.signs gaps
cmp proof.signs "$d/proof.signs"
cmp open "$d/open"
cmp gaps "$d/gaps"
gzip -dc "$d/proof.tsv.gz" | cmp - proof
for k in "$r" "$s" "$u" "$p"; do
    moves <<<"$k" >legal
    echo "$k $(comm -12 legal covered | wc -l)/$(wc -l <legal) verified White wins"
    comm -23 legal covered | sed "s/^$k//" | paste -sd' '
done
