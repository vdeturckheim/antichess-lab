#!/usr/bin/env bash
# Rebuild the White win against 18...Kg6 and audit the remaining replies.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$(realpath "$2")/white
    bash "$d/../../../../recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
cd "$2"
moves(){ "$w/check" --positions | "$w/expand" | cut -f1 | sort; }
trees(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" | cmp - "$1.sign"
}
dags(){
    for v in verify verifybits; do
        "$white/$v" "$1" <"$1/manifest" >"$1/$v"
    done
    cmp "$1/verify" "$1/verifybits"
    cut -f1,2 "$1/verify" | cmp - "$1/manifest"
}
root=$(cat "$d/root")
u=${root}c4f7e8f7
k=${u}h3g1
moves <<<"$root" | cmp - <(echo "${root}c4f7")
moves <<<"${root}c4f7" | cmp - <(echo "$u")
# Recover the complete GPU screening population from the legal lists.
moves <<<"$u" | moves >inputs
[[ $(wc -l <inputs) == 432 ]]
zstd -qdc "$d/scores.zst" | awk '$1==1{print $2}' | sort | cmp - inputs
zstd -qdc "$d/trees.zst" >trees
trees trees
cmp trees.sign "$d/trees.tsv"
awk '$2!=1 || seen[$1]++{exit 1}' trees.sign
# White moved last in the 25 refutations. Black wins from these keys.
awk -v n=${#k} 'length($1)==n{print $1}' trees.sign >black
[[ $(wc -l <black) == 25 ]]
cat black <(echo "$k") | sort | cmp - <(moves <<<"$u")
mkdir cuts
i=0
while read -r key rest; do
    i=$((i+1))
    [[ $key == "$k"* ]]
    zstd -qdc "$d/$i.dag.zst" >"cuts/$i.dag"
done <"$d/dags.tsv"
cut -f1,2 "$d/dags.tsv" >cuts/manifest
dags cuts
cmp cuts/verify "$d/dags.tsv"
# The two knight routes arrive on exactly the same board with the
# same clock. The full joined proof still needs two fresh checks.
g=${k}f7g6
printf '%s\n' "${g}c3c4e7c8c4d5c8e7" "${g}c3c4e7g8c4d5g8e7" | "$w/check" --positions | cut -f2 | sort -u >meeting
[[ $(wc -l <meeting) == 1 ]]
mkdir knight
ln cuts/2.dag knight/1.dag
sed -n '2p' cuts/manifest >knight/manifest
grep "^${g}c3c4" trees >kg6.trees
"$white/join" "$g" /dev/null kg6.trees merged knight/manifest knight >kg6.gaps
test ! -s kg6.gaps
printf '%s\t1\n' "$g" >merged/manifest
dags merged
cmp merged/verify "$d/kg6.tsv"
[[ $(head -1 merged/1.dag) == c3c4 ]]
awk -v k="$k" 'index($1,k)==1{print $1}' trees.sign cuts/verify merged/verify | sort -u >white
comm -12 white <(moves <<<"$k") >won
comm -23 <(moves <<<"$k") white >open
[[ $(wc -l <won) == 9 && $(wc -l <open) == 9 ]]
cut -c1-4 "$d/strategy" | sed "s/^/$k/" | sort | cmp - <(cat open <(echo "$g") | sort)
while read -r branch; do
    v=$k$branch
    moves <<<"$v" >legal
    if [[ $branch == f7g6c3c4 ]]; then
        # ...Nc8 is covered inside the freshly reverified parent.
        printf '%s\n' "${v}e7c8" >>white
        sort -u -o white white
    fi
    comm -23 legal white >remaining
    printf '%s\t%s\t%s\t%s\n' "$branch" "$(wc -l <legal)" \
        "$(comm -12 legal white | wc -l)" "$(sed "s/^$v//" remaining | paste -sd, -)"
done <"$d/strategy" | sed 's/\t$/\t-/' >coverage.tsv
# After 19.a7 Kf7 all five initial king steps give the same FEN.
# Substitute full histories and replay each partial set independently.
from=${k}f7g8a6a7g8f7
for a in e6 e8 f6 g6 g8; do
    p=${k}f7${a}a6a7${a}f7
    echo "$p" | "$w/check" --positions | cut -f2 >>aliases
    sed -n "s/^${from}c3c4/${p}c3c4/p" trees >alias
    trees alias
    [[ $(wc -l <alias.sign) == 15 ]]
    comm -23 <(moves <<<"${p}c3c4") <(cut -f1 alias.sign) | \
        cmp - <(printf '%s\n' "${p}c3c4e7d5" "${p}c3c4e7g6" "${p}c3c4e7g8")
done
[[ $(sort -u aliases | wc -l) == 1 ]]
cat merged/verify coverage.tsv
# Check which early replies still occur on unresolved paths when all
# selected White moves are played together, starting at 16...Ne7.
awk -v k="$k" 'index($1,k)==1 && $1!=k' trees >parts
rc=0
"$white/join" "$root" /dev/null parts joint cuts/manifest cuts >pending.tsv || rc=$?
[[ $rc == 2 && ! -e joint/1.dag ]]
awk -F '\t' -v k="$k" '$2!="missing" || index($1,k)!=1 {exit 1} {print substr($1,1,length(k)+4)}' pending.tsv | sort -u | cmp - open
sort pending.tsv | cmp - "$d/pending.tsv"
cmp coverage.tsv "$d/coverage.tsv"
# Recheck the two 19.g4 wins with the knight and king steps reversed.
mkdir swapped
for m in 4 5; do
    ln "cuts/$m.dag" "swapped/$((m-3)).dag"
done
for a in e8 g6; do
    old=${k}e7g8g3g4f7${a}
    alt=${k}f7${a}g3g4e7g8
    printf '%s\n' "$old" "$alt" | "$w/check" --positions | cut -f2 | sort -u >fen
    [[ $(wc -l <fen) == 1 ]]
    printf '%s\t1\n' "$alt" >>swapped/manifest
done
dags swapped
cut -f2- swapped/verify | cmp - <(sed -n '4,5p' cuts/verify | cut -f2-)
