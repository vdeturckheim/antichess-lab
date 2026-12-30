#!/usr/bin/env bash
# Validate complete strategies and re-run the original cut after two updates.
# No use of a live database, tablebase, GPU or scout scores for acceptance.
set -euo pipefail
export LC_ALL=C
unset PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
umask 077
[[ $# == 4 ]] || { echo 'usage: replay.sh BIN REPLAY_DIR GPU_REPLAY_DIR NEW_OUTPUT' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
m=$(realpath "$2")/mixed
prior=$(realpath "$3")
mkdir "$4"
cd "$4"
root=xc2c4b8c6d2d4c6d4d1d4g7g5c1g5
pivot=${root}a7a6g5e7g8e7d4h8
a=${pivot}e7f5
b=${a}h8f8e8f8
check(){
    "$w/check" <"$1" >"$2"
    "$w/bits" <"$1" |cmp - "$2"
    awk 'NF!=3||seen[$1]++||$3<=0{exit 1}END{if(!NR)exit 1}' "$2"
}
for f in oldwins oldparents nf5;do
    zstd -qdc "$here/$f.tsv.zst" >"$f"
    check "$f" "$f.sign"
    "$w/check" --positions < <(cut -f1 "$f.sign") >"$f.fen"
    awk 'FILENAME==ARGV[1]{if($3!="b")exit 1;keys[$1]=1;next}
        !($1 in keys)||$2!=1{exit 1}' "$f.fen" "$f.sign"
done
awk 'FILENAME==ARGV[1]{allow[$1]=1;next}!($1 in allow){exit 1}
    END{if(FNR!=4)exit 1}' "$prior/after/queue" oldwins.sign
awk 'FILENAME==ARGV[1]{allow[$1]=1;next}!($1 in allow){exit 1}
    END{if(FNR!=3)exit 1}' "$m/paths" oldparents.sign
# Generate both levels of legal White replies. Ensure the policy explicitly
# includes every answer and the missing rows are exactly the named three.
printf '%s\n' "$pivot" "${a}h8f8" |"$w/edges" >edges
awk -v a="$a" -v b="$b" '$NF==a||$NF==b{print $1}' edges|sort >replies
printf '%s\n' "${b}"{g2g3,h2h4,c4c5} |sort >three
[[ $(wc -l <replies) == 22 && $(wc -l <nf5.sign) == 18 ]]
{ cut -f1 nf5.sign;echo "${a}h8f8";cat three; } |sort|cmp - replies
check "$m/support.tsv" support.sign
check "$prior/all" prior.sign
cat "$m/support.tsv" "$prior/all" |"$w/book" private.db add
run(){
    PRIOR_GRAPH=$2 "$w/repair" private.db "$root" black 0 1 16 1 "$1"
    [[ ! -s $1/win.tsv ]]
    "$w/check" --positions <"$1/gaps" |awk -F '\t' '!seen[$2]++{print $1}' >"$1/queue"
    printf '%s\t%s\t%s\n' "$1" "$(wc -l <"$1/gaps")" "$(wc -l <"$1/queue")"
}
run original "$m/paths"
cmp original/queue "$prior/after/queue"
cat oldwins oldparents |"$w/book" private.db add
run extended "$m/paths"
"$w/book" private.db add <nf5
awk -v p="${pivot}e7g8" 'index($1,p)!=1' "$m/paths" >nominated
printf '%s\t0\n' "$a" "$b" >>nominated
awk '{print $1"\t0"}' replies >>nominated
run alternative nominated
{ awk -v p="$pivot" 'index($1,p)!=1' extended/gaps;cat three; }|sort >expected
sort alternative/gaps|cmp - expected
# Bind every finite edge of both graphs to the two independent checkers,
# including transfers to the opposite capture order.
for arm in extended alternative;do
    "$w/book" private.db probe <"$arm/graph" >"$arm/frontier"
    check "$arm/frontier" "$arm/signs"
    awk -v arm="$arm" '$2!=1{exit 1}{nodes+=$3} END{print arm,NR,nodes}' "$arm/signs"
    [[ $(wc -l <"$arm/signs") == $(cut -f8 "$arm/report") ]]
done
# Compare actual old obligations and checked ancestors. For each removed
# obligation, require an exact new leaf or an independently replayed ancestor.
comm -23 <(sort original/gaps) <(sort extended/gaps) >removed
awk 'FILENAME==ARGV[1]{solved[$1]=1;next}
     $1 in solved{direct++;next}
     {covered=0; for(k in solved)if(index($1,k)==1){covered=1;break}
      if(!covered)exit 1;ancestors++}
     END{if(direct!=6||ancestors!=4)exit 1}' extended/signs removed
awk -v p="${pivot}e7g8" 'index($1,p)==1{n++} END{if(n!=62)exit 1}' extended/queue
# Negative evidence for four nominated Black moves, kept outside the
# positive opening cut. Derive all legal continuations before counting.
g3=${b}g2g3f5g3f2g3
echo "$g3" |"$w/edges" |cut -f5|sort -u >options
zstd -qdc "$here/refute.tsv.zst" >refute
check refute refute.sign
printf '%s\n' "${g3}"{a6a5,b7b5,d7d5,f7f5} |sort >losing
cut -f1 refute.sign |sort |cmp - losing
awk '$2!=1{exit 1}' refute.sign
comm -23 options losing >undecided
[[ $(wc -l <options) == 22 && $(wc -l <undecided) == 18 ]]
[[ $(wc -l <extended/gaps) == 222 && $(wc -l <extended/queue) == 127 ]]
[[ $(wc -l <alternative/gaps) == 161 && $(wc -l <alternative/queue) == 68 ]]
echo OPEN
touch COMPLETE
