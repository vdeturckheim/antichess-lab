#!/usr/bin/env bash
# Rediscover the 3.a3 control and search each unsolved sibling with
# an empty position library, ten separate searches on four workers.
set -euo pipefail
export LC_ALL=C
unset WDL WDL_PIECES PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# == 3 && "$2" =~ ^[0-3]$ ]] || { echo "usage: bash fresh.sh WEEK_TOOLS RANK NEW_DIRECTORY" >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
rank=$2
mkdir -- "$3";cd "$3"
awk -v rank="$rank" '$2=="unknown" && (i++%4)==rank {print $1}' "$d/../baseline.tsv" >tasks
while read -r key;do
    mkdir "$key"
    (
        cd "$key"
        /usr/bin/time -o total -f '%e %U %M %x' bash -euo pipefail -c '
            /usr/bin/time -o discovery -f "%e %U %M %x" "$1/repair" empty.db "$2" black 26 64000000 16 "$(( $(date +%s)+520 ))" attempt 2>trace
            if [[ -s attempt/win.tsv ]];then
                "$1/check" <attempt/win.tsv >signed
                "$1/bits" <attempt/win.tsv |cmp - signed
                awk -v k="$2" "NR!=1 || \$1!=k || (\$2!=1 && \$2!=-1){exit 1} END{if(NR!=1)exit 1}" signed
            fi' bash "$w" "$key"
        if [[ "$key" == xc2c4b7b5c4b5d7d6a2a3 ]];then
            sha256sum attempt/win.tsv |cut -d' ' -f1|cmp - "$d/cold.sha256"
        fi
        cat attempt/report total
    )
done <tasks
