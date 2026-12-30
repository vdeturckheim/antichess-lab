#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $2 =~ ^[0-3]$ ]] || { echo "usage: collect.sh WEEK_TOOLS RANK DIRECT_DIR NEW_DIR" >&2;exit 2; }
w=$(realpath "$1")
r=$2
here=$(cd "$(dirname "$0")"/.. && pwd)
mkdir "$4"
out=$(realpath "$4")
cd "$3"
awk -v rank="$r" '$2=="unknown" && (i++%4)==rank {print $1}' "$here/../baseline.tsv" |cmp - tasks
while read -r k;do
    (
        cd "$k"
        read -r sec user peak rc <total
        read -r elapsed cpu rss status <discovery
        [[ $rc == 0 && $status == 0 ]]
        read -r key side steps sign size gaps n hits inserts <attempt/report
        [[ $k == "$key" && $side == black && $steps == "$(wc -l <trace)" ]]
        if [[ $sign != 0 ]];then
            "$w/check" <attempt/win.tsv |cmp - signed
            "$w/bits" <attempt/win.tsv |cmp - signed
            printf '%s\t%s\t%s\n' "$k" "$sign" "$size" |cmp - signed
            sha256sum attempt/win.tsv|awk -v k="$k" '{print k"\t"$1}' >>"$out/sha256.tsv"
        else
            [[ ! -s attempt/win.tsv && $size == 0 ]]
        fi
        expanded=$(awk '{n+=$6}END{printf "%.0f",n}' trace)
        awk -v k="$k" '{print k"\t"$0}' trace >>"$out/traces.tsv"
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$r" "$(cat attempt/report)" "$expanded" "$elapsed" "$cpu" "$rss" "$status" "$sec" "$user" "$peak" "$rc" >>"$out/results.tsv"
    )
done <tasks
cut -f1-12 "$out/results.tsv"
