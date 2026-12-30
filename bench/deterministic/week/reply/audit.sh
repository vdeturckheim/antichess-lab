#!/usr/bin/env bash
# Offline audit of the archived six-stage reply survey. No search or book access.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: audit.sh BIN_DIRECTORY' >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
for rank in A B C D;do
    dir=$p/cohort/$rank
    gzip -dc "$dir/all.tsv.gz" >"$rank.book"
    for v in check bits;do "$w/$v" <"$rank.book" |cmp - "$dir/signs";done
    gzip -dc "$dir/measures.gz" >metrics
    awk -F'\t' '
        BEGIN{split("480000 270000 1750000 3350000 29500000 4400000",cap," ")}
        NF!=9 || $1!~/^[1-6]$/ || $3!~/^(-1|0|1)$/ {exit 1}
        {
            for(j=4;j<=7;j++)if($j!~/^[0-9]+$/)exit 1
            i=$1
            if($6>cap[i])exit 1
            if($8=="cache") {
                if(!$3 || $4 || $5 || $6 || $9!="-")exit 1
            } else if($8=="replay") {
                if(!$3 || $4!=($3<0?1000000000:0) || $5!=($3>0?1000000000:0) || $9!="-")exit 1
            } else if($8=="open") {
                if($3 || !$4 || !$5 || $9!~/^[a-h][1-8][a-h][1-8][nbrqk]?$/)exit 1
            } else if($8=="risk" || $8=="unsafe") {
                if($3 || $4!=1 || $5!=1)exit 1
            } else exit 1
            n[i]++;c[i]+=($8=="cache");p[i]+=($8=="replay");u[i]+=!$3;e[i]+=$6;t[i]+=$7
        }
        END{for(i=1;i<=6;i++)print i,n[i],c[i],p[i],u[i],e[i],t[i]}' metrics |cmp - "$dir/totals"
    awk '$3 {print $2,$3}' metrics |sort >expect
    awk '{print $1,$2}' "$dir/signs"|sort |cmp - expect
    cat metrics >>all
done
cat {A,B,C,D}.book >proofs
"$w/check" <proofs >replay
"$w/bits" <proofs |cmp - replay
awk '{n+=$3;b+=($2==1);w+=($2==-1)}
    END{print NR,"unique proofs",b,"Black",w,"White",n,"expanded nodes"
        if(NR!=901 || b!=753 || w!=148 || n!=1067181)exit 1}' replay

# A duplicate or illegal history must fail even when it has sign zero.
cut -f2 all |"$w/check" --positions >survey
awk 'NF!=7 || $3!="b"{exit 1} END{if(NR!=4474)exit 1}' survey
echo 'stage histories cache replay risk/unsafe expansions microseconds'
awk '{i=$1;count[i]++;n[i]+=$6;t[i]+=$7;hit[i]+=($8=="cache");wins[i]+=($8=="replay");unsafe[i]+=($8=="unsafe"||$8=="risk")}
    END{for(i=1;i<=6;i++)print i,count[i],hit[i],wins[i],unsafe[i],n[i],t[i]}' all
for i in {1..6};do awk -v i="$i" '$1==i{print $2}' all |sort >"keys$i";done

# First replay the two eliminated Black moves after 3.a3. Each has
# precisely one White answer, 4.bxa6 (en passant against 3...a5).
"$w/check" --positions <"$p/../../d6-open.txt" >start
"$w/expand" <start |cut -f1 |sort >scope
[[ $(wc -l <start) == 109 && $(wc -l <scope) == 1181 && $(wc -l <keys1) == 709 ]]
auto=$p/../shortcut/automatic
gzip -dc "$auto/short.tsv.gz" |
    sed -e 'h;s/^xc2c4b7b5c4b5d7d6a2a3a7a6/xc2c4b7b5c4b5d7d6a2a3a7a5/;p;g' >both
for v in check bits;do "$w/$v" <both |cmp - "$auto/pair";done
awk '$2!=1{exit 1}{print $1}' "$auto/pair" >excluded
"$w/check" --positions <excluded |"$w/expand" |cut -f1 |sort >captures
printf '%s\n' xc2c4b7b5c4b5d7d6a2a3a7a{5,6}b5a6 |cmp - captures
cut -f1 start |sort |comm -23 - excluded >live
"$w/check" --positions <live |"$w/expand" |cut -f1 |sort >remaining
[[ $(wc -l <live) == 107 && $(wc -l <remaining) == 1179 ]]
comm -23 scope captures |cmp - remaining

# The exchange snapshot supplies the other 470 exclusions, each a
# Black win after White moved. Stream both passes to keep disk use low.
zstd -qdc "$p/support.tsv.zst" |"$w/check" >support
zstd -qdc "$p/support.tsv.zst" |"$w/bits" |cmp - support
awk '$2!=1{exit 1}{n+=$3}END{if(NR!=470 || n!=4568766)exit 1}' support
cut -f1 support |sort >known4
cat known4 keys1 |sort |cmp - remaining
echo '2d156fde3a387a957528e30e9f69ab4457f574b0e7655276b92f6db9704fc74b  keys1' |sha256sum -c -
echo 'Stage 1: 109 replies / 1181 answers -> 107 / 1179 -> 470 Black wins + 709 targets'

# Select the exact Black-to-move seeds before expanding both plies. In
# particular 3.Qc2 Nc6 4.Qxc6 and 3.Qa4 have different continuations.
base=xc2c4b7b5c4b5d7d6
goal=${base}f2f4b8c6b5c6c8b7c6b7d8d7b7a8qd7c8a8c8
awk 'substr($0,22,4)=="b8c6"' keys1 >seeds2
awk 'substr($0,26)=="b5c6c8b7c6b7"' keys2 >seeds3
for m in a2a3 b1a3 b2b3 b2b4 f2f4;do echo "$base${m}b8c6b5c6c8b7c6b7d8d7b7a8q";done >seeds4
echo "$goal" >seeds5
printf '%s\n' "$goal"{e8d8c8c7,e8d8c8d8,g8h6c8c7,g8h6c8e8} >seeds6
echo 'stage seeds Black_moves White_replies White_refutations'
for spec in '2 8 184 2362 32' '3 7 147 907 19' '4 5 125 285 6' '5 1 17 40 1' '6 4 46 171 23';do
    read -r i seeds black white refuted <<<"$spec"
    comm -23 "seeds$i" "keys$((i-1))" >extra
    [[ ! -s extra && $(wc -l <"seeds$i") == "$seeds" ]]
    "$w/check" --positions <"seeds$i" |"$w/expand" >choices
    "$w/expand" <choices |cut -f1 |sort |cmp - "keys$i"
    [[ $(wc -l <choices) == "$black" && $(wc -l <"keys$i") == "$white" ]]
    # An immediate Black move fails if White has even one winning answer.
    # Require independent replay of the composed parent, too.
    cut -f1 choices >parents
    "$w/combine" parents proofs >fold
    "$w/check" <fold >signs
    "$w/bits" <fold |cmp - signs
    awk -v n="$refuted" '$2!=1{exit 1}END{if(NR!=n)exit 1}' signs
    echo "$spec"
done

# A missing proof cannot become a win through the spine assembler.
for move in a2a3 a2a4 b1a3 b2b3 b2b4 f2f4;do
    path=${base}${move}b8c6b5c6c8b7c6b7d8d7b7a8q
    if [[ $move == a2a4 ]];then path=${path%q}k;fi
    bash "$p/spine.sh" "$w" "$path" proofs "$move"
    [[ $(wc -l <"$move/siblings") == 4 && $(<"$move/missing") == "$path" ]]
    [[ ! -s $move/refuted && ! -e $move/VERIFIED ]]
done
bash "$p/spine.sh" "$w" "$goal" proofs f4
[[ $(wc -l <f4/siblings) == 5 && $(<f4/missing) == "$goal" ]]
[[ ! -s f4/refuted && ! -e f4/VERIFIED ]]
grep -Fxq "$(printf '%s\t1\t114' "${goal%c8}a7")" f4/signs

# An alternative for Black on move five. All five promotions lose for
# White here, but the extra capture 6.fxg5 prevents a complete strategy.
g5=${base}f2f4b8c6b5c6c8b7c6b7g7g5f4g5
bash "$p/spine.sh" "$w" "$g5" proofs g5
[[ $(<g5/counts) == '5 153' && $(<g5/missing) == "$g5" ]]
[[ ! -s g5/refuted && ! -e g5/VERIFIED ]]

# Even if 8.Qxe8 were closed, 7...e5 fails to the sibling 8.Qxc7.
bash "$p/spine.sh" "$w" "${goal}e7e5c8e8" proofs e5
printf '%s\t-1\t55\n' "${goal}e7e5c8c7" |cmp - e5/refuted
[[ ! -e e5/VERIFIED ]]
# A corrupt required certificate must be an error, not a successful report.
printf '%s\t{}\n' "$goal" >corrupt
if bash "$p/spine.sh" "$w" "$goal" corrupt invalid >out 2>err;then exit 1;fi
[[ -s err && ! -e invalid/VERIFIED ]]

# Positive control. Cut two proof edges from the public 3.f3 win.
# The fixed wrapper is a property of this fixture only. The final splice
# must restore the exact input bytes as well as the independent result.
known=${base}f2f3
gzip -dc "$p/../../../c4root/f3.json.gz" |awk -v k="$known" 'NF{print k "\t" $0}' >original
wrapper='{"outcome":"win","children":[{"move":"c8g4","proof":{"outcome":"loss","children":[{"move":"f3g4","proof":'
awk -F'\t' -v pre="$wrapper" 'NF!=2 || index($2,pre)!=1 || substr($2,length($2)-5)!="}]}}]}"{exit 1}
    {print $1 "c8g4f3g4\t" substr($2,length(pre)+1,length($2)-length(pre)-6)}' original >child
bash "$p/spine.sh" "$w" "${known}c8g4f3g4" child positive
[[ -e positive/VERIFIED && ! -s positive/missing && ! -s positive/refuted ]]
printf '%s\t1\t480713\n' "$known" |cmp - positive/outcome
cmp original positive/complete.tsv
echo 'PASS six promotion cuts, 7.Qxc8, 6.fxg5, 7...e5 refutation and full 3.f3 splice'
