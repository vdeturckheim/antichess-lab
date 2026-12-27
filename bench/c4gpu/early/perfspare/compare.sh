#!/usr/bin/env bash
# Usage: bash compare.sh /path/to/frozen-snapshot [rounds]
# Set REF_BINARY to compare with an installed copy of spare.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flags=(-std=c++20 -O3 -ffp-contract=off)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
if [[ -n ${REF_BINARY:-} ]];then
    ln -s "$(realpath "$REF_BINARY")" "$tmp/ref"
else
    "${CXX:-g++}" "${flags[@]}" "$p/../spare.cpp" -o "$tmp/ref"
fi
"${CXX:-g++}" "${flags[@]}" "$p/spare-fast.cpp" -o "$tmp/fast"
cd "${1:?frozen directory}"
echo 'round,stage,limit,first,ref_s,fast_s,ref_cpu_s,fast_cpu_s,ref_rss_kib,fast_rss_kib,rows,sha256'
for ((r=1;r<=${2:-1};r++));do
    for width in 64 128 192 384 576;do
        for order in 'ref fast' 'fast ref';do
            for stage in select open;do
                for bin in $order;do
                    if [[ $stage == select ]];then
                        command=("$tmp/$bin" todo.tsv latest.tsv estimates tried "$width")
                    elif [[ $bin == ref ]];then
                        command=(awk -F'\t' 'FILENAME==ARGV[1]{f[$1]=$2;next}
                           $2==0 && ($1 in f) && f[$1]==$7 {print $1}' "$tmp/tasks" latest.tsv)
                    else
                        command=("$tmp/fast" --open "$tmp/tasks" latest.tsv)
                    fi
                    /usr/bin/time -f '%e %U %S %M' -o "$tmp/$bin.time" "${command[@]}" >"$tmp/$bin.out"
                done
                cmp "$tmp/ref.out" "$tmp/fast.out"
                if [[ $stage == select ]];then cp "$tmp/ref.out" "$tmp/tasks";fi
                rows=$(wc -l <"$tmp/ref.out")
                hash=$(sha256sum "$tmp/ref.out" | cut -d' ' -f1)
                awk -v wave="$r" -v stage="$stage" -v width="$width" -v first="${order%% *}" -v count="$rows" -v hash="$hash" '
                  NR==1{wall=$1;cpu=$2+$3;rss=$4}
                  NR==2{printf "%d,%s,%d,%s,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%s\n",wave,stage,width,first,wall,$1,cpu,$2+$3,rss,$4,count,hash}
                ' "$tmp/ref.time" "$tmp/fast.time"
            done
        done
    done
done
