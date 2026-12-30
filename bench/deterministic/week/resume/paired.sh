#!/usr/bin/env bash
# Compare a cold restart and a resumed planner after a common warm-up.
# The input directory is a private, frozen snapshot. Never use a live ledger.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=1 SCOUT_PARENTS=0 WIDTH=256 STEPS=20 TREE_NODES=1600000
export BUDGETS=32000 SCOUT_POLICY=counter128 WARM=4
p=$(cd "$(dirname "$0")"/.. && pwd)
b=$(realpath "$1")
owner=$(realpath "$2")
tools=$(realpath "$3")
inputs=$(realpath "$4")
mkdir "$5"
cd "$5"
[[ ! -e "$inputs/pool.db-wal" && ! -e "$inputs/pool.db-journal" ]]
for arm in warm restart resume;do
    mkdir "$arm"
    (
        cd "$arm"
        for name in seed index hints;do ln -s "$inputs/$name" "$name";done
        export LEDGER=$PWD/pool.db
        unset RESUME_DB
        if [[ $arm == warm ]];then
            export RNG=40 MODE=1 RESUME_DB=$PWD/state.db
            if [[ -s $inputs/pool.db ]];then cp "$inputs/pool.db" pool.db;fi
            if [[ -s $inputs/rolling ]];then cp "$inputs/rolling" rolling;fi
        else
            export RNG=41 MODE=2
            cp ../warm/pool.db pool.db
            cp ../warm/next rolling
            if [[ $arm == resume ]];then
                export RESUME_DB=$PWD/state.db
                cp ../warm/state.db state.db
                if [[ -s $inputs/preload ]];then
                    "$b/preload" "$RESUME_DB" <"$inputs/preload"
                fi
            fi
        fi
        t=$(date +%s%N)
        bash "$p/epoch.sh" "$b" "$owner" "$tools/check" "$tools/bits" "$((t/1000000000+300))"
        echo $((($(date +%s%N)-t)/1000)) >wall
        if [[ -s intermediate.tsv || -s claims.tsv ]];then
            bash "$p/validate.sh" "$tools" "$PWD" "$PWD"
        fi
        if [[ $arm == warm ]];then
            (if [[ -s rolling ]];then cat rolling;fi;cat unknown)|tail -n360000 >next
        fi
        : >scores
        for f in runs/*.tar.zst;do
            tar -I zstd -xOf "$f" gpu/scores.tsv >>scores
        done
        awk -v arm="$arm" -v us="$(cat wall)" '
            FILENAME==ARGV[1]{cost+=$8;next}
            FNR>1{q+=$4;s+=$5;parents+=$7;near+=$8;micros+=$3}
            END{print arm,q,cost,s,parents,near,micros,us}
        ' scores rounds.tsv
    )
done
