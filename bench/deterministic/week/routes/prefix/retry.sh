#!/usr/bin/env bash
# Run the ordinary splitter first. Keep the first pass even if a retry fails.
# Never treat an open path, a repetition or an absent result as a draw.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]] || { echo 'usage: retry.sh TOOLS BIN HISTORY SLOTS NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
k=$3
cap=$4
[[ $k =~ ^xc2c4[a-h1-8kqrn]+$ && $cap =~ ^[1-9][0-9]*$ ]]
echo "$k" | "$w/check" --positions | awk '$3!="b"{exit 1} END{if(NR!=1)exit 1}'
mkdir "$5"
cd "$5"
printf '1\t0\t0\t%s\n' "$k" >sample
mkdir -p result/1
for m in control guarded; do
    exe=$w/jobs/split
    if [[ $m == guarded ]];then
        "$w/join" --safe <result/1/control.open >eligible
        if cmp -s eligible result/1/control.open;then break;fi
        exe=$bin/split
    fi
    out=result/1/$m
    "$exe" "$k" black "$cap" 13 5 6 "$out.open" >"$out.tsv" 2>"$out.log"
    IFS=, read -r key expanded used trees gaps seconds <"$out.log"
    [[ $key == "$k" ]]
    printf '1\t%s\t%s\t%s\t%s\t%s\t%s\n' "$m" "$expanded" "$used" "$trees" "$gaps" "$seconds" >>result/raw.tsv
done
ALLOW_SINGLE=1 bash "$d/verify.sh" "$w" "$bin/children" sample checks result
cat checks/verified
