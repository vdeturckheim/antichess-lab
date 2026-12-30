#!/usr/bin/env bash
# Alternative overlay on joint/switch. Recheck both orders after transplant.
set -euo pipefail
umask 077
export LC_ALL=C
unset PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# == 4 ]] || { echo 'usage: replay.sh BIN JOINT_SOURCE SWITCH_RUN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1"); audit=$(realpath "$2/audit"); src=$(realpath "$3")
s=$(cd "$(dirname "$0")" && pwd)
[[ -e $src/COMPLETE && -s $src/support && -s $src/gaps ]]
mkdir "$4";cd "$4"
branch=${FORK_B3:-0}
[[ $branch == 0 || $branch == 1 ]]
root=xc2c4b8c6d2d4
base=${root}c6d4d1d4g7g5c1g5a7a6
q=${base}d4d7e8d7g5e7g8e7
b=${base}g5e7g8e7d4d7e8d7
x=${base}d4h8c7c5g5e7e8e7h8h7
check(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1"|cmp - "$1.sign"
}
"$audit" "$src/support" "$src/gaps"|cmp - "$src/active"
[[ $(wc -l <"$src/gaps") == 65 && $(wc -l <"$src/queue") == 32 ]]
keep(){
    awk -v change="$branch" -v q="$q" -v b="$b" -v x="$x" '
        index($1,x)==1 {next}
        (index($1,q)==1 || index($1,b)==1) &&
        (substr($1,length(q)+1)~/^g2g3f8h6h2h3/ || (change && substr($1,length(q)+1)~/^b2b3/)) {next}
        {print}' "$1"
}
keep "$src/support" >support
keep "$src/gaps" >gaps
[[ $(wc -l <gaps) == $((53-6*branch)) ]]
for i in queen main badplans;do zstd -qdc "$s/$i.zst" >"$i";done
awk -v x="$x" 'index($1,x)!=1{exit 1}END{if(NR!=4)exit 1}' queen
cat queen >>support
echo "${x}e7d6h7g8d8c7g8f8c7b6f8d6" >>gaps
awk -v q="$q" 'index($1,q)!=1 || substr($1,length(q)+1)!~/^(b2b3c7c5|g2g3f8h6h2h3d7e6)....$/{exit 1}END{if(NR!=33)exit 1}' main
printf '%s\n' "${q}"{b2b3a6a5,b2b3b7b6,g2g3f8h6h2h3d7e6b1d2d8d2,g2g3f8h6h2h3d7e6e1d2d8d2} |sort >expected
cut -f1 badplans |sort |cmp - expected
# The transfer is only a scheduling hint. Validate all four histories and
# the opposite order of captures regardless of the active b3 option.
check main
awk '$2!=1{exit 1}' main.sign
sed "s/^$q/$b/" main >mirrored
check mirrored
awk '$2!=1{exit 1}' mirrored.sign
for p in "$q" "$b";do
    awk -v q="$q" -v change="$branch" 'change || substr($1,length(q)+1,4)!="b2b3"' main |sed "s/^$q/$p/" >>support
    sed "s/^$q/$p/" badplans >>counterexamples
    if [[ $branch == 1 ]];then printf '%s\n' "${p}b2b3c7c5"{b1d2,b3b4} >>gaps;fi
    printf '%s\n' "${p}g2g3f8h6h2h3d7e6"{b1d2h6d2e1d2,e1d2h6d2b1d2}d8d2 >>meeting
done
check counterexamples
# Count every legal Black seventh move, including a move whose child has
# no reply. Keep all White wins separate from the proposed Black proof.
printf '%s\n' "${q}"{b2b3,c4c5,g2g3,h2h3} |"$w/edges" >grandchildren
cut -f2 edges.tsv|sort -u >legal
[[ $(wc -l <legal) == 95 ]]
zstd -qdc "$s/white.zst" >white
for order in "$q" "$b";do
    sed "s/^$q/$order/" white >"$order.refuted"
    check "$order.refuted"
    awk '$2!=1{exit 1}' "$order.refuted.sign"
done
cut -f1 "$q.refuted.sign"|sort >excluded
comm -23 excluded legal >invalid
[[ ! -s invalid ]]
comm -23 legal excluded >unclassified
awk -v q="$q" 'FILENAME==ARGV[1]{hit[$1]=1;next}
    {k=substr($1,length(q)+1,4);n[k]++;if($1 in hit)r[k]++}
    END{for(k in n)print k,r[k],n[k]}' excluded legal |sort >reply-counts
cat reply-counts
cut -f1 counterexamples.sign |"$w/check" --positions |awk '$3!="w"{exit 1}'
awk '$2!=1{exit 1}END{if(NR!=8)exit 1}' counterexamples.sign
"$w/check" --positions <meeting |awk -F '\t' 'NR==1{fen=$2} $2!=fen{exit 1} END{if(NR!=4)exit 1}'
cat meeting >>gaps
"$audit" support gaps >active
check support
"$w/check" --positions <gaps >positions
awk -F '\t' '!seen[$2]++{print $1}' positions >queue
awk '{board[$2 FS $3 FS $4 FS $5]++}
     END{print "OPEN",NR,length(board)}' positions
wc -l queue
[[ $(wc -l <gaps) == $((58-2*branch)) && $(wc -l <queue) == $((26-branch)) ]]
[[ $(awk '/h7h5a2a6$/{n++} END{print n+0}' gaps) == $((2-2*branch)) ]]
awk '{n+=$3}END{print "WITNESSES",NR,n}' support.sign
"$w/book" proof.db add <support
awk '{print $1,0}' support gaps >paths
PRIOR_GRAPH=$PWD/paths "$w/repair" proof.db "$root" black 0 1 16 1 result
[[ ! -s result/win.tsv ]]
sort gaps |cmp - <(sort result/gaps)
touch COMPLETE
