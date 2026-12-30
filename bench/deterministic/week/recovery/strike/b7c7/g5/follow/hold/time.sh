#!/usr/bin/env bash
# Compare two policy builds under identical input, seed files and CPU affinity.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
before=$(realpath "$1")
after=$(realpath "$2")
mkdir "$3"
cd "$3"
: "${WDL:?set WDL to local antichess tables}"
k=$(cut -c1-129 "$p/root")
zstd -qdc "$p/test-seeds.zst" >seed
zstd -qdc "$p/test-policy.zst" >sample
pin=()
if [[ -n ${CORE:-} ]];then pin=(taskset -c "$CORE");fi
printf 'trial\tbuild\tstage\twall_s\tuser_s\tsystem_s\tpeak_kib\n' >timings.tsv
trial=0
for build in before after after before;do
    b=${!build}
    ((++trial))
    # Stage boundaries include process startup. Check every byte.
    for stage in propose bits mail;do
        cmd=(/usr/bin/time -o run.time -f '%e\t%U\t%S\t%M' "${pin[@]}" "$b/$stage" "$k")
        if [[ $stage == propose ]];then
            "${cmd[@]}" seed 24000000 8 /dev/null >candidate 2>"$trial.log"
            cmp sample candidate
        else
            "${cmd[@]}" <candidate |cmp - "$p/test-stats"
        fi
        printf '%s\t%s\t%s\t%s\n' "$trial" "$build" "$stage" "$(cat run.time)" >>timings.tsv
    done
done
cat timings.tsv
