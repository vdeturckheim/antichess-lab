#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: run.sh EXIT_BIN WEEK_BIN DRAFT NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set WDL to the local table directories}"
jobs=${JOBS:-4}
[[ $jobs =~ ^([1-9]|[12][0-9]|3[0-2])$ ]] || exit 2
bin=$(realpath -e "$1/exits")
check=$(realpath -e "$2/check")
plan=$(realpath -e "$3")
[[ -s $plan && -x $check && -x $bin ]]
mkdir -- "$4"
cd "$4"
"$check" --positions <"$plan" | awk -F'\t' '
    NF!=2 || !/^x/ {exit 1}
    {print $1 >"read.keys"; split($2,a," "); b=a[1]; gsub(/[^A-Za-z]/,"",b)}
    length(b)==5 && !seen[a[1],a[2],a[4]]++ {print $1}
' >five.keys
cmp "$plan" read.keys
printf 'round\tcap\tprofile\tscale\tinputs\tproposals\tgaps\tpaths\texpanded\tused\treused\n' >counts.tsv
cp "$plan" extended.plan
cp five.keys gaps
run() {
    local id=$1 cap=$2 profile=$3 scale=$4 p pid failed=0
    local -a pids=()
    [[ -s gaps ]] || return 0
    mkdir "$id"
    split -n "l/$jobs" gaps "$id/job-"
    for p in "$id"/job-??; do
        /usr/bin/time -o "$p.time" -f '%e %U %M %x' "$bin" "$cap" "$profile" "$scale" \
          "$p.gaps" "$p.log" <"$p" >"$p.paths" 2>"$p.err" &
        pids+=("$!")
    done
    for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
    (( failed == 0 )) || return 1
    cut -f7 "$id"/job-??.log |cmp - gaps
    cat "$id"/job-??.gaps >gaps
    cat "$id"/job-??.paths >>extended.plan
    awk -v id="$id" -v cap="$cap" -v pr="$profile" -v scale="$scale" \
      -v paths="$(cat "$id"/job-??.paths|wc -l)" \
      '{success+=$1; e+=$2; used+=$3; reused+=$4}
       END{OFS="\t"; print id,cap,pr,scale,NR,success,NR-success,paths,e,used,reused}' \
      "$id"/job-??.log >>counts.tsv
}
run small 156000 13 4
run medium 4840000 13 4
run large 16900000 14 0
cat counts.tsv
echo "Draft only. $(wc -l <gaps) five-piece inputs remain without a four-piece continuation."
