#!/usr/bin/env bash
# Offline replay of anonymized pilot measurements. No search or live book.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
(cd "$p";sha256sum -c --quiet SHA256SUMS)
replay(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
echo 'worker roots rounds queries direct aliases us initial_signed final_signed cpu_attempts cpu_steps'
for r in A B C D;do
    a=$p/$r
    (cd "$a";sha256sum -c --quiet summary.sha256)
    [[ $(<"$a/settings") == '51 3 256 16000,64000,256000 bands128' ]]
    cut -f2 "$a/ROUTES" |sort |cmp - "$a/seed"
    "$w/check" --positions <"$a/seed" >start
    awk 'NR==FNR{side[$1]=$3;next}side[$2]!=substr($3,1,1){exit 1}' start "$a/ROUTES"
    "$w/expand" <start |cut -f1 |sort >expanded
    cat expanded >>answers
    for file in start roots;do
        awk 'NF!=8||$2!=0{exit 1}{print $1}' "$a/$file.tsv"|sort|cmp - "$a/seed"
    done
    for file in initial replies;do
        awk 'NF!=8||$2!~/^[01]$/{exit 1}{print $1}' "$a/$file.tsv"|sort|cmp - expanded
    done
    # Verify all raw GPU strategies and the CPU-replayed aliases. The
    # higher level cut may overlap these histories or use warm witnesses.
    zstd -qdc "$a/batch.tsv.zst" >batch
    cut -f3- batch >leaves
    replay leaves
    zstd -qdc "$a/verified.tsv.zst" >cut
    replay cut
    cat cut.signs >>cuts
    cat leaves.signs >>direct
    awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
        s[$1]!=$2 || (NF==4 && s[$3]!=$4){exit 1}' cut.signs \
        "$a"/{boundary,claims,intermediate}.tsv
    awk '$2{print $1,$2}' "$a/replies.tsv" |sort >final
    awk '{print $1,$2}' "$a/claims.tsv" |sort |cmp - final
    awk '$2{print $1,$2}' "$a/initial.tsv" |sort >before
    comm -23 before final >lost
    [[ ! -s lost ]]
    cat before >>old
    cat final >>end
    gzip -dc "$a/passes.tsv.gz" >passes
    awk '$2!="round"{print}' passes >>allpasses
    awk -F'\t' '
        FILENAME==ARGV[1] {
            if(NF!=4 || $1<1 || $1>24 || $2!~/^(alias|direct)$/)exit 1
            c[$1,$2]++;next
        }
        FILENAME==ARGV[2] {
            if($2=="round")next
            if(NF!=13 || $2!=++pass[$1] || $3!=16000*4^($2-1))exit 1
            verified[$1]+=$7;next
        }
        FNR==1{next}
        NF!=11 || $1!=FNR-1 || $4!=256 || $5!=c[$1,"direct"] || $6!=c[$1,"alias"] ||
            $5!=verified[$1] || pass[$1]!=3 {exit 1}
        {n++;q+=$4;d+=$5;a+=$6;t+=$3}
        END{if(n!=24)exit 1;print n,q,d,a,t}
    ' batch passes "$a/rounds.tsv" >gpu
    awk 'NF!=9||$2!~/^(black|white)$/||$4!~/^[01]$/{exit 1}
        {n+=$3}END{print NR,n}' "$a/cpu.tsv" >cpu
    echo "$r $(wc -l <start) $(cat gpu) $(wc -l <before) $(wc -l <final) $(cat cpu)"
    cat "$a/cpu.tsv" >>attempts
    cat "$a/seed" >>seeds
    cat gpu >>summary
done
"$w/check" --positions <seeds >positions
[[ $(wc -l <positions) == 18 && $(wc -l <answers) == 343 ]]
[[ $(wc -l <old) == 24 && $(wc -l <end) == 99 ]]
awk 'seen[$1] && seen[$1]!=$2{exit 1}{seen[$1]=$2}
    END{if(NR!=9441 || length(seen)!=8757)exit 1}' direct cuts
awk 'seen[$1]++{exit 1}{n+=$3}END{if(NR!=7922 || n!=554566)exit 1}' direct
awk 'seen[$1]++{exit 1}{n+=$3}END{if(NR!=1519 || n!=170287)exit 1}' cuts
awk '{n+=$4;e+=$6;q+=$10}END{if(n!=33645||e!=148135884||q!=288)exit 1}' allpasses
awk '{d+=$3;a+=$4;t+=$5}END{if(d!=7495||a!=427||t!=32511639)exit 1}' summary
cut -f1 attempts |sort -u |"$w/check" --positions >jobs
cut -f1 jobs |sort >cpu.keys
sort seeds |comm -12 - cpu.keys >shared
[[ $(wc -l <shared) == 4 ]]
awk 'NR==FNR{side[$1]=$3;next}side[$1]!=substr($2,1,1){exit 1}
    {n+=$3}END{if(FNR!=74 || length(side)!=15 || n!=980)exit 1}' jobs attempts
gzip -dc "$p/D/cpu-win.tsv.gz" >win
replay win
awk '$4{print $1 "\t" $4 "\t" $5}' attempts |cmp - win.signs
awk 'NR!=1||$2!=1||$3!=113017{exit 1}' win.signs
echo 'PASS 75 additional signed replies, 0 signed GPU roots, 1 signed CPU target'
