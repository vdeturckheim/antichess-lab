#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh SHORTCUT-BIN NEW-DIR" >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../..")}
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$d/audit.cpp" -o audit
base=$(cat "$week/b6/open.txt")
gzip -dc "$d/a7.gz" >a7.rows
gzip -dc "$d/be2.gz" >b3.rows
sed "s/^${base}b2b3/${base}b2b4/" b3.rows >b4.rows
for group in a7 b3 b4;do
    ./audit "$group" <"$week/b6/open.txt" >"$group.targets"
    awk '$1 ~ /^(a7|bg7|dc4)_black$/{print $2}' "$group.targets"|sort >"$group.required"
    sort -cu "$group.required"
    "$w/check" <"$group.rows" >"$group.checked"
    "$w/bits" <"$group.rows"|cmp - "$group.checked"
    cut -f1 "$group.checked"|sort|cmp - "$group.required"
    awk -v g="$group" 'NF!=3||$2!=1{exit 1} {n+=$3}
      END{if(g=="a7"?(NR!=30||n!=1014):(NR!=27||n!=6313))exit 1;print g,NR,n}' "$group.checked"
    awk '$1 ~ /^(a7|bg7|dc4)_open$/{print $2}' "$group.targets"|"$w/check" --positions >"$group.open"
done
awk '$1=="capture"{print $2}' a7.targets | "$w/check" --positions >after
awk -F'\t' 'NR==1{x=$2} NR==2&&x!=$2{exit 1} NR==3&&x==$2{exit 1} END{if(NR!=3)exit 1}' after
cmp <(cut -f2 b3.open) <(cut -f2 b4.open)
gzip -dc "$d/twins.gz" >b2b3.twins
sed "s/^${base}d2c2c6a7b2b3/${base}d2c2c6a7b2b4/" b2b3.twins >b2b4.twins
for first in b2b3 b2b4;do
    awk -v p="$first" 'index($1,p)==1&&$1 ~ /_black$/{print $2}' a7.targets | sort >"$first.want"
    "$w/check" <"$first.twins" >"$first.sign"
    "$w/bits" <"$first.twins" |cmp - "$first.sign"
    cut -f1 "$first.sign"|sort|cmp - "$first.want"
    awk -v p="$first" 'NF!=3||$2!=1{exit 1}{n+=$3}
      END{if(NR!=30||n!=517)exit 1;print p,NR,n}' "$first.sign"
done
nx=$week/recovery/strike/nxh3/kd8
zstd -qdc "$d/hold.zst" >hold
for verifier in mail bits;do
    "${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$nx/$verifier.cpp" -o "$verifier"
    for order in b3 b4;do
        key=$(awk '$1=="be2"{print $2}' "$order.targets")
        "./$verifier" "$key" black <hold >"$order.$verifier"
        cmp "$order.$verifier" "$d/hold.stats"
    done
done
cat "$d/hold.stats"
