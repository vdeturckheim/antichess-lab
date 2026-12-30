#!/usr/bin/env bash
# Order-balanced retest of the scheduling change and one CUDA policy.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $3 =~ ^[0-3]$ ]] || { echo 'usage: pair.sh TOOLS OWNER RANK NEW_DIR' >&2;exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
r=$3
mkdir "$4"
cd "$4"
if ((r%2));then
    order=(delay counter128 counter128 delay)
else
    order=(counter128 delay delay counter128)
fi
i=0
for tag in "${order[@]}";do
    i=$((i+1))
    /usr/bin/time -o "$i.time" -f '%e %U %M %x' bash "$p/run.sh" "$w" "$owner" "$tag" "$i" >"$i.out" 2>"$i.log"
    read -r sec user rss rc <"$i.time"
    cmp "$i/first/graph" 1/first/graph
    cmp "$i/first/gaps" 1/first/gaps
    read -r hist sign size <"$i/signed"
    [[ $rc == 0 && $sign == 1 && $hist == xc2c4b7b5c4b5d7d6a2a3 ]]
    main=$(awk '{n+=$6}END{printf "%.0f",n}' "$i/trace")
    batch=0
    hits=0
    if [[ $tag == counter128 ]];then
        batch=$(awk 'NR>1{n+=$5}END{printf "%.0f",n}' "$i/batch/rounds.tsv")
        hits=$(wc -l <"$i/batch/signs.tsv")
        awk -v i="$i" 'NR>1{print i"\t"$0}' "$i/batch/rounds.tsv" >>rounds.tsv
    fi
    awk -v i="$i" '{print i"\t"$0}' "$i/trace" >>traces.tsv
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$r" "$i" "$tag" "$sec" "$user" "$rss" "$rc" "$(wc -l <"$i/trace")" "$main" "$batch" "$hits" "$size" "$(cat "$i/digest")" |tee -a results.tsv
done
touch COMPLETE
