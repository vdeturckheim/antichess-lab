#!/usr/bin/env bash
# Compare CPU two-pass, CUDA and hybrid on complete parent paths.
set -euo pipefail
export LC_ALL=C DISCOUNT=14
unset ORDER_MOVE FRONTIER_TT
b=$(realpath "$1")
batch=$(realpath "$2")
audit=$(realpath "$3")
owner=$(realpath "$4")
parents=$(realpath "$5")
mkdir -- "$6"
cd "$6"
"$b/check" --positions <"$parents" >positions
test "$(wc -l <positions)" == "$(sort -u "$parents" |wc -l)"
split -l 480 -d positions group
gpu(){
    local cap=$1 f d
    for f in ../group*;do
        d=$PWD/${f##*/}
        mkdir "$d"
        cp "$f" "$d/tasks"
        (cd "$owner"; PROOFS=$d SCORES=$d/scores ./request "$cap" 0 counter128 "$d")
    done
    shopt -s nullglob
    local files=(group*/*.json)
    awk 'FNR==1{k=FILENAME;sub(/^.*\//,"",k);sub(/\.json$/,"",k);print k"\t"$0}' "${files[@]}" </dev/null >gpu.tsv
    cat group*/scores >scores
    test "$(wc -l <scores)" == "$(wc -l <../positions)"
    awk -F, 'FNR==2{s+=$7}END{print s}' group*/out >gpu.n
}
echo 'trial,arm,roots,cpu_jobs,gpu_expanded,cpu_expanded,raw,parents,wall_us'
trial=0
for arm in ${ORDER:-gpu hybrid direct plus cpu};do
    trial=$((trial+1))
    mkdir "$trial.$arm"
    (
    cd "$trial.$arm"
    echo 0 >cpu.n
    echo 0 >gpu.n
    touch cpu.tsv gpu.tsv jobs
    args=()
    t0=$(date +%s%N)
    case "$arm" in
        cpu) cp ../positions jobs;;
        plus) sed 's/^/+/' ../positions >jobs;args=(--directed);;
        gpu) gpu 1000000;;
        hybrid|direct|retry)
            gpu 32000
            awk -v arm="$arm" 'FILENAME==ARGV[1]{if(NF!=5||seen[$1]++)exit 1
                  if(!$5){p=($2<$3?$2:$3);q=($2<$3?$3:$2)
                     if(arm=="direct")v[$1]=($2<=$3?"+":"-")
                     else if(p<=64&&q>=2*p)v[$1]=(arm=="retry"?($2<=$3?"+":"-"):"")}
                  next}
                  !($1 in seen){exit 1}
                  $1 in v {print v[$1]$0}' scores ../positions >jobs
            if [[ $arm != hybrid ]];then args=(--directed);fi
            ;;
        *) exit 2;;
    esac
    if [[ -s jobs ]];then "$batch" 131072 6 "${args[@]}" <jobs >cpu.tsv 2>cpu.n;fi
    if [[ $arm == retry && -s jobs ]];then
        # Only retry unknown histories. No conflicting status can be hidden.
        awk 'FILENAME==ARGV[1]{done[$1];next}
             FILENAME==ARGV[2]{if($2<=20||$3<=20)near[$1];next}
             {k=substr($1,2)}
             (k in near) && !(k in done){print (substr($0,1,1)=="+"?"-":"+")substr($0,2)}' \
            cpu.tsv scores jobs >retry
        if [[ -s retry ]];then
            "$batch" 131072 6 --directed <retry >>cpu.tsv 2>retry.n
            awk '{s+=$1}END{print s}' cpu.n retry.n >total.n
            mv total.n cpu.n
            cat retry >>jobs
        fi
    fi
    cat gpu.tsv cpu.tsv >proofs
    : >raw
    if [[ -s proofs ]];then
        "$b/check" <proofs >raw
        "$audit" <proofs|cmp - raw
    fi
    "$b/combine" "$parents" proofs >joined
    awk -F'\t' '!a[$1]++' joined proofs >certs
    : >signed
    if [[ -s certs ]];then
        "$b/check" <certs >signed
        "$audit" <certs|cmp - signed
    fi
    t1=$(date +%s%N)
    cut -f1,2 signed|sort >signs
    echo "$trial,$arm,$(wc -l <../positions),$(wc -l <jobs),$(cat gpu.n),$(cat cpu.n),$(wc -l <raw),$(wc -l <signed),$(((t1-t0)/1000))"
    )
done
awk '($1 in v) && v[$1]!=$2{exit 1}{v[$1]=$2}' */signs
