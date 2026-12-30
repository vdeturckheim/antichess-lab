#!/usr/bin/env bash
# Rebuild the exact inputs to the parent assembly without a tablebase.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: assemble.sh WEEK_BIN WHITE_BIN RC8_CHECKED NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
g=$(realpath "$d/..")
week=$(realpath "$g/../..")
w=$(realpath "$1")
v=$(realpath "$2")
rc=$(realpath "$3")
mkdir -- "$4"
cd "$4"
g++ -std=c++23 -O3 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(head -1 "$g/rxb1/roots")
echo "$k" |"$w/check" --positions |"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 11 ]]
i=0
mkdir streams
while read -r key id;do
    [[ $id == 1 && $key == "$k"???? ]]
    ((++i))
    suffix=${key#"$k"}
    file=streams/$i.dag
    case "$suffix" in
        e7e6) zstd -dcq "$g/rc8/extra/e6.zst" >"$file" ;;
        e7f8) zstd -dcq "$g/kf8/kf8.zst" >"$file" ;;
        *)
            case "$suffix" in
                a7a6) archive="$g/a6/wins/a7a6.zst" ;;
                e7e8) archive="$g/ke8/ke8.zst" ;;
                *) archive="$g/rxb1/$suffix.zst" ;;
            esac
            zstd -qdc "$archive" |./ranks decode white "$key" >"$file" 2>>sizes ;;
    esac
done <"$d/manifest"
( cd streams && sha256sum -c "$d/digest" )
cut -f1 "$d/manifest" >covered
sort -cu covered
[[ $i == 10 ]]
comm -13 legal covered|cmp - /dev/null
comm -23 legal covered|cmp - <(echo "${k}e7f6")
if [[ ${RECHECK:-1} == 1 ]];then
    "$v/verify" streams <"$d/manifest" >array &
    pid=$!
    "${WHITE_BITS:-$v/verifybits}" streams <"$d/manifest" >bits
    wait "$pid"
    cmp array bits
    cut -f1 array|cmp - covered
    awk 'NF!=6||$2!=1{exit 1}END{if(NR!=10)exit 1}' array
fi
bash "$g/rc8/assemble.sh" "$v" "$rc" join "$d/manifest" streams
cmp join/coverage "$d/coverage"
echo 'Only 19...Kf6 remains in this strategy.'
