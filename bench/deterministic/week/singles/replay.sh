#!/usr/bin/env bash
# Regenerate all legal choices and count outcomes from proof bytes alone.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
check(){
    if [[ ! -s $1 ]];then : >"$1.signs";return;fi
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1"|cmp - "$1.signs"
}
match(){
    awk -v f="$2" '$f!=0{print $1,$f}' "$1" |sort >expected
    awk '{print $1,$2}' "$3.signs"|sort|cmp - expected
}
for arm in A B C D;do
    d=$p/data/$arm
    (cd "$d";sha256sum -c --strict --quiet SHA256SUMS)
    mkdir "$t/$arm";cd "$t/$arm"
    { cat "$d/roots";awk 'length($2)<175&&!$8&&$3>=1{print $2}' "$d/long"; }|sort -u >parents
    "$w/edges" <parents >queue
    for f in support batch cuda high patches;do
        zstd -qdc "$d/$f.zst" >"$f"
        check "$f"
    done
    for f in batch cuda high;do
        zstd -qdc "$d/$f.scores.zst" >"$f.scores"
        match "$f.scores" 5 "$f"
    done
    cut -f1 queue |sort >queries
    cut -f1 batch.scores|sort|cmp - queries
    awk -f "$p/groups.awk" support.signs batch.scores edges.tsv |sort -k6,6n -k8,8n >groups
    cmp groups "$d/groups"
    awk '$3<=3{print $1}' pending.tsv|sort -u >targets
    cmp targets "$d/test.keys"
    cut -f1 "$d/cpu.metrics"|cmp - targets
    cut -f1 cuda.scores|sort|cmp - targets
    awk '!$5{print $1}' cuda.scores|sort >redo
    cut -f1 high.scores|sort|cmp - redo
    awk '$7=="risk"{print $1}' "$d/cpu.metrics" >risk
    awk '$2{exit 1}{print $1}' "$d/larger.metrics"|cmp - risk
    gzip -dc "$d/cpu.gz" >cpu
    check cpu
    match "$d/cpu.metrics" 2 cpu
    awk '!$5&&!$7&&$6>0&&$6<=3{print $2}' groups|sort -u >choices
    cat support cpu cuda high >proofs
    "$w/combine" choices proofs >new
    check new
    for f in cpu cuda high;do
        awk '{print $1,$2}' "$f.signs" >>"$t/$f.history"
    done
    awk -v a="$arm" 'FILENAME==ARGV[1]{s[$1];next}
        !($1 in s){exit 1}{r+=($2==1);w+=($2==-1)}
        END{print a,length(s),w+0,r+0}' choices new.signs|tee -a "$t/results"
done
cd "$t"
awk '{s+=$2;w+=$3;r+=$4}END{if(s!=637||w||r!=48)exit 1}' results
for f in cpu cuda high;do
    awk -v a="$f" '{b+=($2==1)}END{print a,NR,b+0,NR-b}' "$f.history"
done
bash "$p/select.sh" "$w" >next
test "$(wc -l <next)" == 188
echo 'PASS 637 Black choices, 48 ruled out, 188 representatives for deeper searches'
