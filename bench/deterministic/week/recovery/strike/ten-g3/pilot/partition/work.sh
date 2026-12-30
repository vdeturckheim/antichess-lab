#!/usr/bin/env bash
# Run a disjoint set of candidate subproofs. Success needs replay here and at assembly.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 && $2 =~ ^(white|black)$ && $4 =~ ^[0-9]+$ ]] || { echo 'usage: work.sh PILOT_BIN SIDE JOBS RANK NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?supply antichess table directories}"
bin=$(realpath "$1")
export PILOT_SIDE=$2
jobs=$(realpath "$3")
rank=$4
p=$(realpath "$(dirname "$0")/..")
mkdir "$5";cd "$5"
ulimit -c 0
ulimit -v "${VM_KIB:-6320000}"
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT PILOT_REPLAN PILOT_REPLAN_QUIET
mkdir result
awk -v r="$rank" '$1==r{print NR,$2,$3,$4}' "$jobs" >local
: >result/index
: >result/cost
for cfg in ${PROFILES:-3.13.6.8700000.5 3.14.5.22800000.5 3.13.6.39600000.6 4.16.4.32100000.6};do
    IFS=. read -r men profile scale budget prune <<<"$cfg"
    export PILOT_PRUNE=$prune WDL_PIECES=$prune
    while read -r n key sign mass;do
        if [[ -e "result/$n.zst" ]];then continue;fi
        (( $(awk '/^MemAvailable:/{print $2}' /proc/meminfo) > ${MIN_RAM_KB:-26000000} )) || exit 6
        (( $(df -Pk . |awk 'NR==2{print $4}') > ${MIN_FREE_KB:-132000000} )) || exit 7
        export PILOT_SIGN=$sign
        d=$n.$cfg
        rc=0
        /usr/bin/time -f '%e %M' -o "$d.cost" timeout -k10 "${SECONDS_LIMIT:-300}" \
            bash "$p/run.sh" "$bin" "$key" "$d" "$men" "$budget" "${STEPS:-7400000}" "$profile" "$scale" >"$d.log" 2>&1 || rc=$?
        read -r wall peak < <(tail -1 "$d.cost")
        printf '%s\t%s\t%s\t%s\t%s\n' "$n" "$cfg" "$rc" "$wall" "$peak" >>result/cost
        if [[ $rc == 0 ]];then
            cmp <(printf '%s\t%s\n' "$key" "$sign") <(cut -f1,2 "$d/verified/sign")
            zstd -q -5 -c "$d/verified/1.dag" >"result/$n.zst"
            printf '%s\t%s\n' "$n" "$(cat "$d/verified/sign")" >>result/index
        fi
    done <local
    if [[ $(wc -l <local) == $(wc -l <result/index) ]];then break;fi
done
awk 'FILENAME==ARGV[1]{covered[$1];next} !($1 in covered){print $1}' result/index local >result/pending
wc -l result/{index,pending}
touch DONE
