#!/usr/bin/env bash
# Each process searches one position with one target color. Use the same
# executable and DFPN options on both arms, toggling only the local pool.
set -euo pipefail
export LC_ALL=C
unset POOL REPACK ORDER_MOVE
if [[ ${1:-} == --one ]];then
    cd "$2"
    IFS=$'\t' read -r key fen <task
    colors=(white black)
    [[ $fen == *" w "* ]] || colors=(black white)
    arms=(plain pool)
    if (( 10#$2 % 2 == 0 ));then arms=(pool plain);fi
    for arm in "${arms[@]}";do
        t0=$(date +%s%N)
        imports=0 expanded=0 rejected=0 sign=unknown nodes=0 attempts=0
        for color in "${colors[@]}";do
            unset POOL
            if [[ $arm == pool ]];then export POOL=$pool/$color.bin;fi
            f=$arm.$color
            TARGET_COLOR=$color "$exe/solve" "$SLOTS" 18 6 0 "$f.json" <<<"$fen" >"$f.csv" 2>"$f.log"
            IFS=, read -r result _ n _ <"$f.csv"
            hits=$(awk '$1=="#imports"{print $2}' "$f.log")
            [[ $hits =~ ^[0-9]+$ ]]
            expanded=$((expanded+n))
            imports=$((imports+hits))
            attempts=$((attempts+1))
            if [[ -s $f.json ]];then
                { printf '%s\t' "$key";cat "$f.json"; } >candidate
                if "$b/check" <candidate >sign 2>>"$f.log";then
                    read -r _ sign nodes <sign
                    mv candidate "$arm.proof"
                    break
                fi
                rejected=$((rejected+1))
            elif [[ $result == rejected ]];then rejected=$((rejected+1));fi
        done
        t1=$(date +%s%N)
        printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' "$key" "$arm" "$SLOTS" "$BISHOP_FILTER" "$sign" "$nodes" "$attempts" "$expanded" "$imports" "$rejected" "$(((t1-t0)/1000))" >>metrics
    done
    exit 0
fi
self=$(realpath "$0")
b=$(realpath "$1")
exe=$(realpath "$2")
pool=$(realpath "$3")
keys=$(realpath "$4")
mkdir -- "$5"
cd "$5"
export b exe pool DISCOUNT=14 BLACK_DEPTH=96 SLOTS=${SLOTS:-262144} BISHOP_FILTER=${BISHOP_FILTER:-0}
workers=${WORKERS:-4}
[[ $workers =~ ^[1-4]$ && $SLOTS =~ ^[1-9][0-9]{0,7}$ && $BISHOP_FILTER =~ ^[01]$ ]]
"$b/check" --positions <"$keys" >positions
awk '{k=sprintf("%06d",NR);print k}' positions |xargs -n 200 mkdir
awk '{f=sprintf("%06d/task",NR);print >f;close(f);print sprintf("%06d",NR)}' positions >queue
xargs -n1 -P "$workers" bash "$self" --one <queue
echo key,arm,slots_per_pass,bishop_filter,sign,nodes,attempts,expanded,imports,rejected,wall_us >result.csv
cat */metrics >>result.csv
shopt -s nullglob
for arm in plain pool;do
    files=(*/"$arm.proof")
    cat "${files[@]}" </dev/null >"$arm.tsv"
    : >"$arm.signs"
    if [[ -s $arm.tsv ]];then
        "$b/check" <"$arm.tsv" >"$arm.signs"
        "$exe/audit" <"$arm.tsv" |cmp - "$arm.signs"
    fi
done
awk -F, 'NR>1{
    if($5!="unknown"){if(($1 in s)&&s[$1]!=$5)exit 1;s[$1]=$5;win[$2]++}
    all[$2]++;ex[$2]+=$8;hits[$2]+=$9;bad[$2]+=$10;t[$2]+=$11}
    END{for(a in all)print a,all[a],win[a]+0,ex[a],hits[a],bad[a],t[a]/1e6}' result.csv
