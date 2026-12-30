#!/usr/bin/env bash
# Generate everything, or audit an existing run without replacing any files.
set -euo pipefail
export LC_ALL=C ANTICHESS_TRACE_MISSING=1
[[ $# == 1 || ( $# == 2 && $2 == --audit ) ]] || { echo 'usage: replay.sh RUN_DIRECTORY [--audit]' >&2;exit 2; }
: "${WDL:?Supply absolute directories of local antichess tables}"
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-4}
d=$(cd "$(dirname "$0")" && pwd)
locked=$d/../../alternatives/bc6/overlap/ne7/king/h5/kg6/locked
unset LOCK_PREV
if [[ $# == 1 ]];then mkdir "$1";fi
cd "$1"
out=$(mktemp -d "$PWD/audit.XXXXXX")
printf '%s\n' "$out"
sed 's/h2h1k$/h2h1n/' "$locked/test" >"$out/kn.test"
for layer in 45 34 35;do
    b=t$layer
    if [[ $# == 1 ]];then LOCK_LAYER=$layer bash "$d/build.sh" "$b";fi
    for m in KK KN;do
        k=$b/$m
        label=$out/$layer-$m
        push=()
        if [[ $layer == 35 ]];then push=("t45/$m-out.bin" "t34/$m-out.bin");fi
        testfile=/dev/null
        if [[ $layer == 45 ]];then
            testfile=$locked/test
            if [[ $m == KN ]];then testfile=$out/kn.test;fi
        fi
        if [[ $# == 1 ]];then
            /usr/bin/time -f '%e %U %M %x' -o "$k.time" "$b/warm" "$m" "$k.bin" "${push[@]}" >"$k.tsv"
            awk -F'\t' 'NF!=8||$7!=0{exit 1}END{if(NR!=1)exit 1}' "$k.tsv"
            bash "$d/compare.sh" "$b" "$k.bin" "$k-pairs"
            ln "$k-pairs/1.bin" "$k-out.bin"
        fi
        # Compare with the previous sweep even when the last sweep changed.
        export LOCK_PREV=$label.prev
        ref=()
        if [[ $layer$m == 45KK && -n ${KK_REFERENCE:-} ]];then ref=("$KK_REFERENCE");fi
        "$b/propagate" cuda "$k.bin" "$label.tmp" "${ref[@]}" >"$label.run" 2>"$label.device"
        cmp "$label.tmp" "$k-out.bin"
        /usr/bin/time -o "$label.time" -f '%e %U %M %x' "$b/validate" "$k.bin" "$label.tmp" "${push[@]}" \
            <"$testfile" >"$label.history" 2>"$label.val"
        cat "$label.val"
        unset LOCK_PREV
        rm "$label.tmp" "$label.prev"
    done
done
paste <(cut -f1,2 "$out/45-KK.history") <(cut -f2 "$out/45-KN.history") |cmp - "$d/data/histories.tsv"
awk '{print $1"\t"($2>0 && $2<=99)"\t"$3}' "$locked/rank.tsv" |cmp - "$out/45-KK.history"
sha256sum -c "$d/data/layers.sha256"
# Bad inputs should fail without producing usable marks.
printf '\006' >"$out/short"
if t45/propagate cpu "$out/short" "$out/bad" 2>/dev/null;then exit 1;fi
if t45/propagate cpu t34/KK.bin "$out/bad" 2>/dev/null;then exit 1;fi
if t35/warm KN "$out/bad" t45/KK-out.bin t34/KN-out.bin 2>/dev/null;then exit 1;fi
if t45/validate t45/KK.bin t45/KN-out.bin </dev/null 2>/dev/null;then exit 1;fi
touch "$out/PASSED"
