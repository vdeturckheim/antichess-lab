#!/usr/bin/env bash
# From d6-48. Each compact process gets a fixed pool. The foreground
# worker retains exclusive control over the graph and journal.
set -euo pipefail
umask 077
export LC_ALL=C
if [[ $1 == --job ]];then
    k=$2
    [[ $k =~ ^xc2c4b7b5c4b5d7d6[a-h1-8nrbqk]+$ && ${#k} -le 216 ]] || exit 2
    [[ ! -e ../STOP ]] && (( $(date +%s)+95<end )) || exit 0
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>49000000 )) || { sleep 3;exit 0; }
    awk -F'\t' -v k="$k" '$1==k{print $2;exit}' tasks >"jobs/$k.fen"
    if timeout -k 2 90 "$tools/compact" "$limit" 20 "$scale" "$slack" "jobs/$k.json" <"jobs/$k.fen" >"jobs/$k.csv" 2>"jobs/$k.log";then
        printf '%s\t%s\n' "$mark" "$k" >>../attempts
    else
        echo "$k $?" >>failed
    fi
    exit 0
fi
self=$(realpath "$0")
root=$PWD
tools=$(realpath "$1")
end=$2
scripts=$(cd "$(dirname "$0")"/../reuseaudit && pwd)
[[ $end =~ ^[0-9]+$ && -x $tools/compact && -x $tools/seedreach && -x $tools/remap && -x ./audit ]]
mkdir -p portfolio
cd portfolio
exec 8>lock
flock -n 8
touch attempts
run(){
    mkdir "$dir";cd "$dir"
    local src=$root/latest.tsv
    info=$(stat -c '%s %y' "$src")
    trap 'rm -f status' EXIT
    cp --reflink=auto "$src" status
    [[ -s status && $info == "$(stat -c '%s %y' "$src")" ]] || exit 4
    awk -F'\t' 'length($1)==25&&$2==0{print $1"\t"$7}' status >roots
    [[ -s roots ]] || exit 4
    REACH_COST=1 "$tools/seedreach" status roots >routes
    rm status
    # Every third-reply root is White to move.
    sign=1
    if [[ $color == black ]];then sign=-1;fi
    awk -F'\t' -v sign="$sign" '$5==sign && $7<1400000{print $7"\t"$1"\t"$2}' routes |
      sort -nk1,1 |cut -f2- >pivots
    mark=$color,$limit,$scale,$depth,$slack
    awk -F'\t' -v tag="$mark" 'FILENAME==ARGV[1]{if($1==tag)a[$2]=1;next}
      !a[$1]++{print}' ../attempts pivots roots >tasks
    echo "$mark $(wc -l <pivots) $(wc -l <tasks)"
    [[ -s tasks ]] || exit 0
    export limit scale slack tools end mark
    export TARGET_COLOR=$color BLACK_DEPTH=$depth
    local workers=$((230000000 / limit))
    if ((workers>4));then workers=4;fi
    ((workers>=1))
    mkdir jobs
    cut -f1 tasks |xargs -n1 -P"$workers" bash "$self" --job
    shopt -s nullglob
    : >proofs
    for f in jobs/*.json;do
        k=${f##*/};k=${k%.json}
        [[ -s jobs/$k.csv ]] || continue
        printf '%s\t' "$k" >>proofs
        cat "$f" >>proofs
    done
    [[ -s proofs ]] || exit 0
    bash "$scripts/rescue.sh" "$root" "$tools/remap" "$root/audit" d6 "$PWD/proofs" --stage
}
# Rotate target, material scale, cutoff and threshold slack.
while read -r limit scale depth slack color;do
    [[ ! -e STOP ]] && (( $(date +%s)+120 < end )) || break
    (( $(df -Pk .|awk 'END{print $4}') > 115000000 )) || break
    for attempt in 1 2 3;do
        dir=trial.$(date +%s).$RANDOM
        echo "$dir $limit $scale $depth $slack $color"
        set +e
        (set -e;run) </dev/null
        rc=$?
        set -e
        echo "status $rc $(date +%s)"
        ((rc==4)) || break
        sleep 3
    done
done <<'POLICIES'
35000000 12 96 4 white
40000000 8 128 6 black
55000000 4 112 16 white
70000000 5 144 4 white
72000000 14 80 8 white
85000000 12 160 0 black
105000000 7 176 12 white
110000000 9 104 5 white
170000000 12 128 3 white
180000000 6 120 8 black
210000000 11 96 0 white
POLICIES
