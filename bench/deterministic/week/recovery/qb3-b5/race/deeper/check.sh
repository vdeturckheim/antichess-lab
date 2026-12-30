#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset WDL JOIN_SELECT JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_COUNTER JOIN_REOPEN
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?week binaries}")
mkdir "$2";cd "$2"
for rank in 0 1 2 3;do
    mkdir "$rank";cd "$rank"
    b="$d/$rank"
    sed -n "$((rank+1))p" "$d/../../keys" >key
    "$w/check" --positions <key|"$w/expand"|cut -f1|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
    cut -f1 "$b/scores.tsv" |sort|cmp - legal
    awk -F, '$7==24000{print $1}' "$b/cpu.csv"|sort |cmp - legal
    zstd -dcq "$b/proofs.zst" >cpu
    zstd -dcq "$b/gpu.zst" >gpu
    for x in gpu cpu;do
        "$w/check" <"$x" >"$x.sign"
        "$w/bits" <"$x" |cmp - "$x.sign"
    done
    cmp "$b/signs" cpu.sign
    cmp "$b/gpu.sign" gpu.sign
    awk '$5{print $1,$5}' "$b/scores.tsv" |sort >expected
    awk '{print $1,$2}' gpu.sign |sort|cmp - expected
    awk -F, '$4==1{print $1}' "$b/cpu.csv"|sort >expected
    awk '$2!=1{exit 1}{print $1}' cpu.sign|sort|cmp - expected
    cat cpu gpu|awk '!seen[$1]++' >pool
    "$w/check" <pool >pooled
    "$w/bits" <pool|cmp - pooled
    awk '$2==1{print $1}' pooled >good
    awk 'NR==FNR{ok[$1]=1;next}$1 in ok' good pool >combined
    for source in cpu combined;do
        JOIN_SELECT=1 "$w/join" --forest "$(cat key)" legal "$source" "$source.plan" <key >"$source.result"
        awk -v k="$(cat key)" '$1!=k||$2!=0||$3<1{exit 1}END{if(NR!=1)exit 1}' "$source.result"
    done
    cmp "$b/manifest" cpu.result
    echo "$rank $(wc -l <legal) $(wc -l <cpu.sign) $(wc -l <gpu.sign) $(wc -l <good)"
    cd ..
done
touch COMPLETE
