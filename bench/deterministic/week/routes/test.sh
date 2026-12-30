#!/usr/bin/env bash
# From an empty ledger, rebuild the plan graph and the two transpositions.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
bash "$p/enable.sh" "$w" 0 >state
awk '$3!="open" || $4!=0{exit 1}
    {n+=$6;b+=$7}END{if(NR!=11||n!=27||b!=21)exit 1}' routes.current/routes.tsv
cut -f2 routes.current/tasks.tsv |"$w/check" --positions |
    awk '{print $2,$3,$5}' |sort -u >boards
test "$(wc -l <boards)" = 21
awk '$4==1{n++}$4<0{exit 1}END{if(NR!=580||n!=86)exit 1}' routes.current/choices.tsv
awk '$4==0{print $3}' routes.current/choices.tsv |sort >wanted
# An omitted supporting reply is not a valid smaller cut.
mkdir bad
if (cd bad;"$w/routes" empty.db <../catalog) 2>err;then exit 1;fi
grep -q 'missing supporting proof' err
{ cat catalog;head -1 catalog; } >duplicate
if (cd bad;"$w/routes" ../pool.db <../duplicate) 2>err;then exit 1;fi
grep -q 'bad route endpoint' err
# Check result counts against the reviewed cohorts, including unknown rows.
base=xc2c4b7b5c4b5d7d6
for name in b4-e6-f3 b3-e6-a4;do
    mkdir "$name"
    (
        cd "$name"
        gzip -dc "$p/$name.tsv.gz" >proof
        "$w/check" <proof >sign
        "$w/bits" <proof|cmp - sign
        if [[ $name == b4-e6-f3 ]];then
            root=${base}b2b4e7e6f2f3
            donor=${base}b2b4b8c6b5c6e7e6f2f3
            n=30848
        else
            root=${base}b2b3e7e6a2a4
            donor=${base}a2a4b8c6b5c6e7e6b2b3
            n=46603
        fi
        printf '%s\t1\t%s\n' "$root" "$n" |cmp - sign
        echo "$donor"|"$w/check" --positions >target
        "$w/graft" proof target >donated
        "$w/check" <donated >verified
        "$w/bits" <donated|cmp - verified
        printf '%s\t1\t%s\n' "$donor" "$((n-2))" |cmp - verified
        "$w/book" donor.db add <donated
        echo "$root"|"$w/link" 1 donor.db >partial 2>one
        test ! -s partial
        echo "$root"|"$w/link" 2 donor.db >joined 2>two
        cmp proof joined
        echo "$root"|LINK_FULL=1 "$w/link" 2 donor.db 2>full |cmp - joined
        # Demonstrate promotion of the completed strategy into an exact
        # ancestor and rejection of an unsupported Black choice.
        echo "win black $root 0 ${root}b8c6b5c6" |"$w/routes" donor.db
        grep -q $'\tclosed\t1\t' routes.tsv
        cmp proof <(awk -F'\t' -v k="$root" '$1==k' new.tsv)
        "$w/check" <new.tsv >verified
        "$w/bits" <new.tsv|cmp - verified
        # Use a refuted claim with a known Black win at its root.
        "$w/book" donor.db add <proof
        echo "failure white $root 0 ${root}b8c6" |"$w/routes" donor.db
        grep -q $'\tfailed\t1\t' routes.tsv
        test ! -s tasks.tsv
    )
done
for d in "$p/data"/{A,B,C,D};do
    gzip -dc "$d/choices.tsv.gz" >choices
    "$w/check" <choices >signs
    "$w/bits" <choices |cmp - signs
    awk -F'\t' '$6{print $1"\t"$6"\t"$7}' "$d/joined.tsv"|cmp - signs
    for run in links pruned5 pruned8;do
        awk -F'\t' 'NF!=9||$8{exit 1}{print $1"\t"$6"\t"$7}' "$d/$run.tsv" >"$run"
    done
    cmp links pruned5
    cmp links pruned8
done
cut -f1 "$p/data"/{A,B,C,D}/joined.tsv|sort|cmp - wanted
cat "$p/data"/{A,B,C,D}/links.tsv |
    awk -F'\t' '$6{print $1"\t"$6"\t"$7}'|cmp - b3-e6-a4/sign
{ gzip -dc "$p"/../reply/cohort/*/measures.gz |awk '$1==1{print $2}'; } |
    grep -vx "${base}b2b4e7e6f2f3"|sort >expected
cut -f1 "$p/data"/{A,B,C,D}/links.tsv|sort|cmp - expected
mkdir nested
(
    cd nested
    # Rank 2 owns both the outer 12.Nc3 plan and its descendants.
    awk '$1==2' ../routes.current/tasks.tsv >both
    for inner in 0 1;do
        awk -v inner="$inner" -f "$p/seeds.awk" both >"$inner"
        awk '{for(k in seen)if(index(k,$2)==1||index($2,k)==1)exit 1;seen[$2]++}' "$inner"
    done
    cat 0 1|sort -u|cmp - <(sort both)
    gzip -dc "$p/e6.tsv.gz" >support
    "$w/check" <support >signs
    "$w/bits" <support|cmp - signs
    "$w/book" e6.db add <support
    "$w/routes" e6.db <"$p/e6.paths"
    awk '$3!="open"{exit 1}{n+=$5;b+=$6}END{if(NR!=7||n!=28||b!=8)exit 1}' routes.tsv
)
echo 'PASS 11 plans, 21 boards, 708 opening targets, 494 interior choices and two reconstructed fourth moves'
