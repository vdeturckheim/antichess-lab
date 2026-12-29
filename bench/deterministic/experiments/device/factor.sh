#!/usr/bin/env bash
# From the Kd8 worker's socket owner directory. Ordered wave inputs.
set -euo pipefail
umask 077
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
id=$1
case "$id" in A)offset=0;; B)offset=1;; C)offset=2;; D)offset=3;; *)exit 2;; esac
out=$(realpath -m "$2")
mkdir "$out"
for ((wave=291;wave<=294;wave++));do
    f=$out/$wave
    gzip -dc "${3:-$d/$id-holdout.tsv.gz}" |awk -F'\t' -v id="$id" -v w="$wave" '$1==id && $2==w{print $3"\t"$4}' >"$f"
    n=$(wc -l <"$f")
    (( n>0 && n<=192 ))
    # Balanced orders. Each mode occurs once in each ordinal per worker.
    orders=(0132 1203 2310 3021)
    order=${orders[$(((wave+offset)%4))]}
    for pos in 0 1 2 3;do
        arm=${order:pos:1}
        dest=$out/$wave.$arm
        ORDER=$((arm%2)) BUDGET=$((4000000+1500000*(arm/2))) bash "$d/queue-test.sh" "$f" "$dest" >&2
        printf '%s,%d,%d,%d,%s\n' "$id" "$wave" "$n" "$pos" "$(cat "$dest/metrics")"
    done
    awk -F'\t' '($1 in seen)&&seen[$1]!=$2{exit 1}{seen[$1]=$2}' "$out"/"$wave".*/0/signs
done

# Follow-up using the same inputs and independent, alternating pair order.
mkdir "$out/wide"
for wave in 291 292 293 294;do
    order="0 1"
    if (( (wave+offset)%2 ));then order="1 0";fi
    f=$out/$wave
    ORDER="$order" BUDGET=9000000 bash "$d/queue-test.sh" "$f" "$out/wide/$wave" >&2
    awk -F, -v k="$id,$wave,$(wc -l <"$f")" '{print k","$1","$0}' "$out/wide/$wave/metrics"
    awk -F'\t' '($1 in seen)&&seen[$1]!=$2{exit 1}{seen[$1]=$2}' \
        "$out"/"$wave".*/0/signs "$out/wide/$wave"/*/signs
done
