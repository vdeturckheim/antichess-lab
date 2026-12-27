#!/usr/bin/env bash
# Compare the stock selector and the optional Linux selector on the same files.
# Arguments: frozen directory, first turn, number of turns, optional width.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
frozen=$(cd "${1:?frozen directory}" && pwd)
first=${2:-316}
turns=${3:-6}
width=${4:-17}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flags=(-O3 -std=c++20 -ffp-contract=off)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
if [[ -z ${REF_BINARY:-} ]];then
    "${CXX:-g++}" "${flags[@]}" "$p/../rank.cpp" -o "$tmp/ref"
else
    ln -s "$(realpath "$REF_BINARY")" "$tmp/ref"
fi
if [[ -z ${FAST_BINARY:-} ]];then
    "${CXX:-g++}" "${flags[@]}" "$p/rank-fast.cpp" -o "$tmp/fast"
else
    ln -s "$(realpath "$FAST_BINARY")" "$tmp/fast"
fi
cd "$frozen"
echo 'turn,input,order,ref_s,fast_s,ref_cpu_s,fast_cpu_s,ref_rss_kib,fast_rss_kib,rows,sha256'
for ((turn=first;turn<first+turns;turn++));do
    for input in children todo;do
        args=()
        limit=2400
        if [[ $input == todo ]];then
            args=(waves spare-runs/tried parent)
            limit=330
        fi
        for order in 'ref fast' 'fast ref';do
            for bin in $order;do
                /usr/bin/time -f '%e %U %S %M' -o "$tmp/$bin.time" "$tmp/$bin" "$width" "$turn" "$limit" estimates "$input.tsv" rank.jitter "${args[@]}" >"$tmp/$bin.rows"
            done
            cmp "$tmp/ref.rows" "$tmp/fast.rows"
            rows=$(wc -l <"$tmp/ref.rows")
            hash=$(sha256sum "$tmp/ref.rows"|cut -d' ' -f1)
            awk -v turn="$turn" -v input="$input" -v first="${order%% *}" -v rows="$rows" -v hash="$hash" '
                NR==1{wall=$1;cpu=$2+$3;rss=$4}
                NR==2{printf "%d,%s,%s,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%s\n",turn,input,first,wall,$1,cpu,$2+$3,rss,$4,rows,hash}
            ' "$tmp/ref.time" "$tmp/fast.time"
        done
    done
done
