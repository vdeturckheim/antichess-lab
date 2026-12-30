#!/usr/bin/env bash
# Full initial histories on each checker. No tables are used.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 4 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_DAG_BIN [RD2.dag NEW_DIR]' >&2; exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
extra=
if [[ $# == 4 ]];then extra=$(realpath "$3");save=$(realpath -m "$4");fi
w=$(realpath "$1")
a=$(realpath "$2")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
base=$(cat "$d/../root")
for line in "${base}g3g4a5b4c3b4h8d8" \
            "${base%????????????}g8e7d2c3b6a5g3g4a5b4c3b4h8d8" \
            "${base%????}a5b4c3b4g8e7g3g4h8d8"; do
    for push in h7h6 h7h5; do
        printf '%s\n' "${line}g4g5e7g6e3e4${push}"
    done
done >six
cp six keys
for m in g5h6 g7h6 c1h6; do
    "$w/check" --positions <keys >fen
    "$w/expand" <fen >next
    awk -v m="$m" '{print $1 m}' keys >keys.new
    cut -f1 next |cmp - keys.new
    mv keys.new keys
    # All six FENs, including both clocks, must now agree.
    [[ $(cut -f2- next|sort -u|wc -l) == 1 ]]
done
"$w/check" --positions <keys | "$w/expand" |cut -f1 |sort >legal
[[ $(wc -l <legal) == 132 ]]
gzip -dc "$d/trees.tsv.gz" >trees
while read -r k; do
    awk -F'\t' -v k="$k" '{print k $1 "\t" $2}' trees
done <keys >many
"$w/check" <many >certified
"$w/bits" <many|cmp - certified
awk '$2!=1{exit 1}END{if(NR!=108)exit 1}' certified
cut -f1 certified >covered
mkdir dags
n=0
while read -r m;do
    [[ $m =~ ^[a-h][1-8][a-h][1-8]$ ]]
    zstd -qdc "$d/$m.zst" >"$m.dag"
    while read -r k; do
        ((++n))
        ln "$m.dag" "dags/$n.dag"
        printf '%s\t1\n' "${k}$m"
    done <keys
done <"$d/moves" >manifest
for b in verify verifybits;do
    "$a/$b" dags <manifest >"$b.tsv"
done
cmp verify.tsv verifybits.tsv
cmp verify.tsv "$d/dags.tsv"
awk '$2!=1{exit 1}{print $1}' verify.tsv >>covered
sort covered >seen
comm -13 legal seen |cmp - /dev/null
comm -23 legal seen >open
while read -r k;do echo "${k}d8d2";done <keys |sort |cmp - open
echo 'White wins on 21 of 22 replies across six histories.'
cat open

# Optionally try a new White stream after 22...Rd2 against all six roots.
# The joiner consumes only the first prefix, then both independent checks
# revisit the merged proof from each of the six complete histories.
[[ -n $extra ]] || exit 0
mkdir more
cp "$extra" more/1.dag
k=$(head -n1 keys)
printf '%s\t1\n' "${k}d8d2" >more/manifest
for b in verify verifybits;do
    "$a/$b" more <more/manifest >"more/$b"
done
cmp more/verify more/verifybits
awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' more/verify
awk -F'\t' -v k="$k" '{print k $1 "\t" $2}' trees >first
head -n1 six >start
awk 'NR%6==1' manifest >only
mkdir firstdags
for i in 1 2 3; do ln "dags/$((1+(i-1)*6)).dag" "firstdags/$i.dag"; done
"$a/join" "$(cat start)" /dev/null first combined only firstdags more/manifest more
for i in 2 3 4 5 6;do ln combined/1.dag "combined/$i.dag"; done
awk '{print $1 "\t1"}' six >combined/manifest
# Independent invocations keep memo tables and draw histories separate.
# Limit concurrent checkers when working with large endgame strategies.
jobs=${REPLAY_JOBS:-1}
[[ $jobs =~ ^[1-6]$ ]]
pids=()
wait_group(){
    local pid bad=0
    for pid in "${pids[@]}";do wait "$pid" || bad=1;done
    pids=()
    return "$bad"
}
for i in {1..6};do
    (
        sed -n "${i}p" combined/manifest >"line.$i"
        for b in verify verifybits;do
            "$a/$b" combined <"line.$i" >"combined/$b.$i"
        done
        cmp "combined/verify.$i" "combined/verifybits.$i"
        awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' "combined/verify.$i"
    ) &
    pids+=($!)
    if ((${#pids[@]} == jobs));then wait_group;fi
done
wait_group
cat combined/verify.{1..6} >combined/verify
cut -f1,2 combined/verify |cmp - combined/manifest
mkdir "$save"
cp combined/1.dag combined/manifest "$save/"
cp combined/verify "$save/sign.tsv"
cat "$save/sign.tsv"
