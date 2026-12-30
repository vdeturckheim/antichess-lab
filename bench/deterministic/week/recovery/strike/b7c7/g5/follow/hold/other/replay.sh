#!/usr/bin/env bash
# Replay White safety strategies with both rule engines. No search or WDL files.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 || $# == 2 ]] || { echo 'usage: replay.sh NEW_OUTPUT [MOVE]' >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../../../../../../../.." && pwd)}
kd=$(realpath "$repo/bench/deterministic/week/recovery/strike/nxh3/kd8")
mkdir "$1"
cd "$1"
moves=(e8d6 e8f6 g7g5)
if [[ $# == 2 ]];then
    [[ " ${moves[*]} " == *" $2 "* && $2 =~ ^[a-h][1-8][a-h][1-8]$ ]]
    moves=("$2")
fi
for v in mail bits;do
    "${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" "$kd/$v.cpp" -o "$v"
done

# 8...Nf6 is followed by Qxe8 Nxe8 and Rxh7 Rxh7, or by the reverse order.
base=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g8f6
printf 'move\torder\tchecker\tseconds\tpeak_KiB\n' >replay.tsv
for move in "${moves[@]}";do
    zstd -qdc "$p/$move.policy.zst" >policy
    awk -v n="$(wc -c <policy)" 'NR!=1||NF!=8||$1!="states"||$3!="choices"||$4!=n||$5!="black_moves"||$7!="terminals"{exit 1}END{if(NR!=1)exit 1}' "$p/$move.stats"
    for order in h1h7h8h7c8e8f6e8 c8e8f6e8h1h7h8h7;do
        key=$base${order}f2g3h7h4g3h4$move
        if [[ $order == c8e8* ]];then
            awk -v k="$key" 'NF!=9||$1!=k||$2!="white"||$3!=1{exit 1}END{if(NR!=1)exit 1}' "$p/$move.request.tsv"
        fi
        tag=$move.$order
        jobs=()
        for v in mail bits;do
            if "./$v" "$key" </dev/null 2>/dev/null;then echo "accepted empty policy" >&2;exit 1;fi
            /usr/bin/time -o "$tag.$v.time" -f '%e\t%M' "./$v" "$key" <policy >"$tag.$v.stats" &
            jobs+=("$!")
        done
        ok=1
        for j in "${jobs[@]}";do wait "$j" || ok=0;done
        [[ $ok == 1 ]]
        for v in mail bits;do
            cmp "$tag.$v.stats" "$p/$move.stats"
            printf '%s\t%s\t%s\t%s\n' "$move" "$order" "$v" "$(cat "$tag.$v.time")" >>replay.tsv
        done
        printf '%s\twhite\tNONLOSS\n' "$key" >>results.tsv
        echo "$tag independently replayed"
    done
done
mv results.tsv VERIFIED
cat VERIFIED
