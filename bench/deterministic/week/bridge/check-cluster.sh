#!/usr/bin/env bash
# Verify target lists, per-rank output and opening-level coverage without SSH.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
dual(){
    : >"$1.sign"
    if [[ -s $1 ]];then
        "$b/check" <"$1" >"$1.sign"
        "$b/bits" <"$1" |cmp - "$1.sign"
    fi
}
for run in match knight41 knight32;do
    mkdir "$run"
    cd "$run"
    for worker in A B C D;do
        d=$p/knight/$worker/$run
        if [[ $run == match ]];then d=$p/match/$worker;fi
        read -r rank count cpu cpu_ms cuda cuda_ms <"$d/metrics"
        [[ $count == "$(wc -l <"$d/keys.tsv")" ]]
        cut -f1 "$d/keys.tsv" >targets
        "$b/check" --positions <targets|cmp - <(cut -f1-2 "$d/keys.tsv")
        cat targets >>keys
        for lane in cpu cuda;do
            gzip -dc "$d/$lane.gz" >current
            dual current
            cmp current.sign "$d/$lane.sign"
            [[ $(wc -l <current.sign) == "${!lane}" ]]
            awk 'FILENAME==ARGV[1]{k[$1];next}!($1 in k){exit 1}' targets current.sign
            cat current.sign >>"$lane.sign"
            cat current >>all
        done
        cut -f1 "$d/cpu.log"|sort|cmp - <(sort targets)
        cut -f1 "$d/scores.tsv"|sort|cmp - <(sort targets)
        cat "$d/cpu.hits" >>hits
        tail -1 "$d/rounds.tsv" >>rounds
    done
    [[ $(sort -u keys|wc -l) == "$(wc -l <keys)" ]]
    awk '($1 in signed) && signed[$1]!=$2{exit 1}{signed[$1]=$2}' cpu.sign cuda.sign
    awk -F'\t' '{if(!($1 in best)||length()<length(best[$1]))best[$1]=$0}
                 END{for(k in best)print best[k]}' all|sort >kept
    dual kept
    printf '%s  ' "$run"
    awk 'FILENAME==ARGV[1]{cpu+=$2;next}FILENAME==ARGV[2]{gpu+=$5;next}
         {n++;s+=$3;a+=($2==1);b+=($2==-1)}
         END{printf "%.0f CPU and %.0f CUDA expansions, %d distinct results (%d +1, %d -1), %.0f nodes\n",cpu,gpu,n,a,b,s}' hits rounds kept.sign
    cd ..
done
[[ $(wc -l <match/keys) == 178 && $(wc -l <match/kept) == 8 ]]
[[ $(wc -l <knight41/kept) == 12 && ! -s knight32/kept ]]
bash "$p/../alternatives/tally.sh" "$b" "$tmp/baseline"
sort knight41/keys |cmp - baseline/legal
sort knight32/keys |cmp - baseline/missing
gzip -dc "$p/knight/new.gz" >new
dual new
awk 'FILENAME==ARGV[1]{s[$1]=$3;next}
     {if($1 in s && s[$1]<$3)print $1,$3,s[$1]}' new.sign baseline/signs|sort|cmp - "$p/knight/diffs"
awk 'FILENAME==ARGV[1]{s[$1]=$3;next}
     !($1 in s)||s[$1]!=$3{exit 1}' knight41/kept.sign new.sign
awk '{s+=$2-$3}END{if(NR!=9||s!=2143)exit 1;print "Nine smaller certificates save",s,"expanded nodes"}' "$p/knight/diffs"
