#!/usr/bin/env bash
# Re-run selected compact tree searches. The independent replay is separate.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: rebuild.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
while read -r key side slots;do
    "$w/jobs/split" "$key" "$side" "$slots" 14 6 1 gaps >proof 2>>stats
    test ! -s gaps
    awk -v k="$key" '$1!=k{exit 1}END{if(NR!=1)exit 1}' proof
    cat proof >>children
    parent=${key%????}
    case "$key" in
        *f8h6h2h6e7e6h6e6) echo "${parent%????}" ;;
        *f8h6c1h6e8f8h6f8a8f8????) echo "${parent%????}";echo "${parent%????????}" ;;
    esac
    echo "$parent"
done <"$d/jobs" >parents
"$w/combine" parents children >full
awk 'NR==FNR{p[$1]=1;next} !p[substr($1,1,length($1)-8)] && !p[substr($1,1,length($1)-4)]' parents full >actual
zstd -qdc "$d/trees.zst" |cmp - actual
"$w/check" <actual |cmp - "$d/sign"
"$w/bits" <actual |cmp - "$d/sign"
