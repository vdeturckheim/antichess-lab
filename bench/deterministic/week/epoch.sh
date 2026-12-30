#!/usr/bin/env bash
# Start from immutable inputs. A committed chunk is independent of the live
# engine, original checkpoint, and CUDA server.
set -euo pipefail
umask 077
export LC_ALL=C OMP_NUM_THREADS=2
W=$(realpath "$1")
owner=$(realpath "$2")
check=$(realpath "$3")
audit=$(realpath "$4")
until=$5
[[ $until =~ ^[1-9][0-9]+$ && ! -e rounds.tsv ]]
mkdir runs
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
coproc ENGINE { exec "$W/tree"; }
pid=$ENGINE_PID
exec 3>&"${ENGINE[1]}" 4<&"${ENGINE[0]}"
channel=${ENGINE[1]}
exec {channel}>&-
read -r state <&4
[[ $state == ready ]]
cp roots.tsv start.tsv
cp replies.tsv initial.tsv
printf 'round\tutc\tus\tqueries\twins\taliases\tinternal\tshallow\tfringe\tnodes\tskips\n' >rounds.tsv
archive(){
    local dest=$1
    (cd "$tmp";tar -cf - tasks.tsv roots.tsv replies.tsv aliases.tsv changes.tsv boundary.tsv claims.tsv \
      gpu/{scores,proofs,rounds}.tsv gpu/COMPLETE |zstd -q -1 -T1 >"$dest.new")
    mv "$dest.new" "$dest"
}
for ((r=1; r<=${STEPS:-160}; ++r));do
    [[ ! -e STOP && ! -e "$W/STOP" ]] || break
    (( $(date +%s) < until-30 )) || break
    if ((r%10==1));then
        (( $(df -Pk . |awk 'END{print $4}') > ${MIN_FREE_KB:-135000000} )) || break
        (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) > ${MIN_RAM_KB:-36500000} )) || break
    fi
    start=$(date +%s%N)
    printf 'plan %s\n' "$tmp" >&3
    read -r n <&4
    [[ $n =~ ^[0-9]+$ ]]
    if ((n==0));then
        cp "$tmp"/{roots,replies,changes,boundary,claims}.tsv .
        echo "frontier exhausted or memory limit $r"
        break
    fi
    "$W/scout" "$owner" "$check" "$audit" "$tmp/gpu" "${BUDGETS:-64000}" <"$tmp/tasks.tsv"
    printf 'apply %s\n' "$tmp" >&3
    read -r ok size skips <&4
    [[ $ok == ok ]]
    if [[ -s $tmp/aliases.tsv ]];then
        "$check" <"$tmp/aliases.tsv" >"$tmp/checked"
        "$audit" <"$tmp/aliases.tsv" |cmp - "$tmp/checked"
    fi
    cp "$tmp"/{roots,replies,boundary,claims}.tsv .
    if [[ -e $tmp/ledger.tsv ]];then cp "$tmp/ledger.tsv" ledger.tsv;fi
    archive "$PWD/runs/$r.tar.zst"
    awk -v r="$r" '{print r"\t"$0}' "$tmp/changes.tsv" >>changes.log
    awk '$5==0 && length($1)<=117{print $1,$2,$3,$4}' "$tmp/gpu/scores.tsv" >>unknown
    read -r raised shallow fringe < <(awk '$3>0{n++;if(length($1)<=33)s++;if(length($1)<=45)k++}
      END{print n+0,s+0,k+0}' "$tmp/changes.tsv")
    end=$(date +%s%N)
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$r" "$((end/1000000000))" "$(((end-start)/1000))" "$n" \
        "$(wc -l <"$tmp/gpu/proofs.tsv")" "$(wc -l <"$tmp/aliases.tsv")" \
        "$raised" "$shallow" "$fringe" "$size" "$skips" >>rounds.tsv
    rm -rf "$tmp/gpu"
    if [[ ${INTERIOR:-0} == 1 ]];then
        if awk 'FILENAME==ARGV[1]{a[$1]=$2;next}!a[$1] && $2{n++}END{exit !n}' start.tsv roots.tsv;then
            echo "interior root requested $r";break
        fi
    elif ! cmp -s initial.tsv replies.tsv && awk 'FILENAME==ARGV[1]{a[$1]=$2;next}!a[$1] && $2{n++}END{exit !n}' initial.tsv replies.tsv;then
        echo "witness requested $r";break
    fi
done
exec 3>&-
wait "$pid"
sha256sum rounds.tsv start.tsv initial.tsv roots.tsv replies.tsv boundary.tsv claims.tsv intermediate.tsv >summary.sha256
touch COMPLETE
