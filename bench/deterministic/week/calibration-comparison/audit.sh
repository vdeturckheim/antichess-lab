#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$1
d=$2
shift 2
:>all.sign
:>raw
:>certificates
for files in "$@"; do
    for t in 0 1;do
        f=$files/$t
        cat "$f.metrics" >>raw
        cut -d' ' -f1-5 "$f.metrics" |cmp - "$f.in"
        awk '$10==1{print $1}' "$f.metrics"|cmp - <(cut -f1 "$f.proofs")
        awk 'NR==FNR{if($10==1)part[++n]=$2 "." $3;next}
            {print >("pass."part[FNR])}' "$f.metrics" "$f.proofs"
        for p in pass.*;do
            [[ -f $p ]] ||continue
            "$w/check" <"$p" >current.sign
            "$w/bits" <"$p" |cmp - current.sign
            cat current.sign >>all.sign
            rm -- "$p"
        done
        cat "$f.proofs" >>certificates
    done
done
sort -k1,1 -k2,2n -k3,3n -k5,5n raw | tr ' ' '\t' >raw.tsv
awk '{if($1 in winner && winner[$1]!=$2)exit 1;winner[$1]=$2}' all.sign
awk -F'\t' '!($1 in x)||length($0)<length(x[$1]){x[$1]=$0}
    END{for (k in x)print x[k]}' certificates|sort -k1,1 >shortest
"$w/check" <shortest >checked.tsv
"$w/bits" <shortest|cmp - checked.tsv
zstd -T1 -q -8 shortest -o shortest.zst
awk -f "$d/matrix.awk" allkeys checked.tsv raw.tsv >matrix.tsv
