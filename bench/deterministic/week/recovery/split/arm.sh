#!/usr/bin/env bash
# Replay each newly found tree twice before using it to evaluate a parent.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=1
b=$(realpath "$1")
parents=$(realpath "$2")
engine=$(realpath "$6")
strategy=$3
slots=$4
mkdir -- "$5"
cd "$5"
count=$(wc -l <"$parents")
((count>=1 && count<=128 && slots>=4096 && slots*count<=46000000))
ceiling=$((count*slots))
grep -q '^x' "$parents"
sort -cu "$parents"
awk 'NR>1&&index($1,k)==1{exit 1}{k=$1}' "$parents"
dual(){
    if [[ ! -s $1 ]];then : >"$1.sign";return;fi
    "$b/check" <"$1" >"$1.sign"
    "$b/bits" <"$1" |cmp - "$1.sign"
}
guard(){
    awk '/^MemAvailable:/{if ($2>=44040192)ok=1}END{exit !ok}' /proc/meminfo
}
now(){ date +%s%N; }
guard
: >calls
start=$(now)
coproc GPU { "$engine"; }
pid=$GPU_PID
call(){
    local input=$1 budget=$2 tag=$3 depth=${4:-0} rows
    rows=$(wc -l <"$input")
    ((rows && rows<=8192 && rows*budget<=ceiling && budget>=256))
    guard
    cp "$input" "$tag.keys"
    printf '%s %s %s %s %s\n' "$budget" "$depth" 1 "$tag.keys" "$tag" >&"${GPU[1]}"
    IFS= read -r reply <&"${GPU[0]}"
    printf '%s\n' "$reply" >"$tag.summary"
    dual "$tag/roots"
    dual "$tag/proved"
    printf '%s\t%s\t' "$tag" "$budget" >>calls
    cat "$tag.summary" >>calls
}
case $strategy in
direct)
    call "$parents" "$slots" first
    cp first/roots result
    cp first/roots.sign result.sign
    ;;
wide|adaptive|select)
    : >pieces
    cp "$parents" nodes
    budget=$ceiling
    if [[ $strategy == wide ]];then
        # Exhaustive full-legal expansion, to at least 64 jobs when possible.
        cp "$parents" todo
        for level in 1 2 3;do
            "$b/check" --positions <todo |"$b/expand" |"$b/join" --safe |sort -u >children
            [[ -s children ]] || break
            if (( $(wc -l <children)>8192 ));then break;fi
            mv children todo
            if (( $(wc -l <todo)>=64 ));then break;fi
            cat todo >>nodes
        done
    else
        # Black is the target. At undecided Black nodes choose one continuation.
        # Retain all White replies and continue solved subtrees to terminals.
        pilot=$((slots/8))
        call "$parents" "$pilot" first 4
        budget=$((ceiling-count*pilot))
        cat first/roots first/proved >pieces
        "$b/join" --safe <first/gaps |sort -u >todo
        if [[ $strategy == select && -s todo ]];then
            # Count unresolved obligations by parent. Prefer small bundles
            # and keep every safe reply for an admitted parent.
            awk 'FILENAME==ARGV[1]{p[$1];next}
                {k=$1;while(!(k in p)){
                    if(length(k)<5)exit 1
                    k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
                }
                parent[$1]=k;gaps[k]++}
                END{for(k in parent)print gaps[parent[k]],parent[k],k}
            ' "$parents" todo |sort -k1,1n -k2,2 -k3,3 |
                awk '$2!=last{take=(used==0 || used+$1<=80);last=$2}
                     take{print $3;used++}' |sort >narrow
            mv narrow todo
        fi
        # Track parents even if a leaf was dropped for draw safety.
        cut -f1 first/proved first/gaps |awk '
           FILENAME==ARGV[1]{p[$1];next}
           {
              k=$1
              while(!(k in p)){
                 if(length(k)<5)exit 1
                 k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
                 print k
              }
           }
        ' "$parents" - |sort -u >>nodes
    fi
    n=$(wc -l <todo)
    if ((n>0));then
        per=$((budget/n))
        call todo "$per" second
        cat second/roots >>pieces
    fi
    "$b/combine" nodes pieces >derived
    dual derived
    cat derived pieces |awk 'FILENAME==ARGV[1]{p[$1];next}($1 in p)&&!seen[$1]++' "$parents" - |sort >result
    dual result
    ;;
*) exit 2;;
esac
printf 'stop\n' >&"${GPU[1]}"
wait "$pid"
finish=$(now)
awk 'FILENAME==ARGV[1]{p[$1];next} !($1 in p) || seen[$1]++ || ($2!=1&&$2!=-1){exit 1}' "$parents" result.sign
awk -v mode="$strategy" -v count="$count" -v limit="$ceiling" -v ns=$((finish-start)) '
    BEGIN{OFS=","}
    FILENAME==ARGV[1]{used+=$2*$3;work+=$4;rejected+=$8;overflow+=$9;kernel+=$11;pack+=$12;jobs+=$3;calls++;next}
    {verified++;nodes+=$3;wins+=($2==1)}
    END{
        if(used>limit)exit 1
        print mode,count,limit,used,jobs,calls,work,kernel,pack,rejected,overflow,verified+0,wins+0,nodes+0,int(ns/1000),verified*1e9/ns
    }
' calls result.sign |tee summary.csv
