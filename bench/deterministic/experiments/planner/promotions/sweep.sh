#!/usr/bin/env bash
# A CPU pass has at most half the total cap. If necessary the solver
# tries the other target color with the same cap and a clean table.
set -euo pipefail
export LC_ALL=C DISCOUNT=14
unset ORDER_MOVE FRONTIER_TT
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
batch=$(realpath "$2")
owner=$(realpath "$3")
audit=$(realpath "$4")
policy=$5
input=$(realpath "${INPUT_KEYS:-$p/keys}")
mkdir "$6"
cd "$6"
"$bin/check" --positions <"$input" >positions
[[ $(wc -l <positions) == "${ROOT_COUNT:-105}" ]]
turn=$(awk 'NR==1{t=$3}$3!=t{exit 1}END{print t}' positions)
case "$turn" in b) black=1;; w) black=-1;; *) exit 2;; esac
echo 'worker,policy,slots,trial,arm,threads,verified,black,white,expanded,wall_us'
for n in ${CAPS:-4096 16384 65536 262144 10400000};do
    [[ $n =~ ^[0-9]{1,8}$ ]] && (( n>=2 && n<=17000000 && n%2==0 )) || exit 2
    i=0
    for arm in ${ORDER:-cpu gpu gpu cpu};do
        i=$((i+1))
        dir=$PWD/$n.$i
        mkdir "$dir"
        cp positions "$dir/tasks"
        t0=$(date +%s%N)
        case "$arm" in
            cpu)
                threads=${WORKERS:-6}
                "$batch" "$((n/2))" "$threads" <positions >"$dir/proofs" 2>"$dir/n"
                expanded=$(cat "$dir/n")
                ;;
            gpu)
                (cd "$owner";PROOFS="$dir" SCORES="$dir/scores" ./request "$n" 0 "$policy" "$dir")
                shopt -s nullglob
                files=("$dir"/*.json)
                # One process to collect all GPU certificates.
                awk 'FNR==1{k=FILENAME;sub(/^.*\//,"",k);sub(/\.json$/,"",k);print k"\t"$0}' \
                    "${files[@]}" </dev/null >"$dir/proofs"
                IFS=, read -r budget threads _ mode _ _ expanded _ < <(tail -1 "$dir/out")
                [[ $threads =~ ^[1-9][0-9]*$ && $mode == "$policy" && $budget == "$n" ]]
                ;;
            *) exit 2;;
        esac
        "$bin/check" <"$dir/proofs" >"$dir/verified"
        "$audit" <"$dir/proofs" |cmp - "$dir/verified"
        t1=$(date +%s%N)
        awk -v black="$black" -v id="${ID:-A}" -v policy="$policy" -v c="$n" -v t="$i" -v a="$arm" -v m="$threads" -v n="$expanded" -v u="$(((t1-t0)/1000))" \
            'BEGIN{OFS=","}{v[$2]++}END{print id,policy,c,t,a,m,NR,v[black]+0,v[-black]+0,n,u}' "$dir/verified"
        cut -f1,2 "$dir/verified" |sort >"$dir/signs"
        if [[ $arm == gpu ]];then
            awk '$5!=0{print $1"\t"$5}' "$dir/scores"|sort|cmp - "$dir/signs"
        fi
    done
done
awk -F'\t' 'FILENAME==ARGV[1]{f[$1];next}
   !($1 in f)||(($1 in a)&&a[$1]!=$2){exit 1}{a[$1]=$2}' positions */signs
