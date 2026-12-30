#!/usr/bin/env bash
# Carry individual selected obligations for longer than one global wave.
set -euo pipefail
umask 077
export LC_ALL=C
w=$(realpath "$1")
db=$(realpath "$2")
side=$3
until=$4
out=$(realpath -m "$5")
input=$(realpath "$6")
mkdir "$out"
cd "$out"
[[ $side == black || $side == white ]]
awk '$1!~/^x[a-h1-8nbrqk]+$/ || seen[$1]++{exit 1}{print $1}' "$input" >keys
run(){
    local k=$1 index=$2 n=0 size p budget plan
    local stamp=$out/$index
    mkdir "$stamp"
    cd "$stamp"
    echo "$k" >key
    while (( $(date +%s) < until-10 && n<${ITERATIONS:-4} ));do
        [[ ! -e $out/STOP && ! -e $w/STOP ]] || break
        (( $(df -Pk .|awk 'END{print $4}')>152000000 )) || break
        (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>40500000 )) || break
        case $((n%4)) in
          0) p=16;budget=7900000;;
          1) p=14;budget=24500000;;
          2) p=13;budget=14000000;;
          3) p=16;budget=34500000;;
        esac
        if [[ -s graph ]];then export PRIOR_GRAPH=$PWD/graph;else unset PRIOR_GRAPH;fi
        n=$((n+1))
        "$w/repair" "$db" "$k" "$side" "${STEPS:-16}" "$budget" "$p" "$until" "$n" 2>"$n.trace"
        cat "$n/report"
        if [[ -s $n/win.tsv ]];then
            "$w/check" <"$n/win.tsv" >signs
            "$w/bits" <"$n/win.tsv" |cmp - signs
            "$w/book" "$db" add <"$n/win.tsv"
            gzip -nc "$n/win.tsv" >solved.tsv.gz
            break
        fi
        if awk '$3 && $7<300000 {ok=1} END{exit !ok}' "$n/report";then
            ln -sfn "$n/graph" graph
        else
            rm -f graph
        fi
    done
    touch DONE
}
export w db side until out
export -f run
awk '{print $1,NR}' keys|xargs -P"${JOBS:-3}" -n2 bash -ec 'run "$@"' _
cat */*/report >reports
sha256sum reports keys >SHA256SUMS
touch COMPLETE
