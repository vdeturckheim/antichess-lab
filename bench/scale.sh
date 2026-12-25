#!/usr/bin/env bash
# Four-ply holdout, never used for selecting the scout policy.
set -eu
ulimit -c 0
export OMP_NUM_THREADS=20
out=build/scale
mkdir -p "$out"
c++ -O3 -std=c++20 tests/replies.cpp -o "$out/replies"
engine=${ENGINE:-build/campaign/solver}
: >"$out/input.tsv"
for seed in 52 153 254 355 456 557 658 759;do
    "$out/replies" "$seed" 4 >>"$out/input.tsv"
done
test "$(wc -l < "$out/input.tsv")" -eq 3200
for n in 400 800 1600 3200;do
    for slots in 500000 1000000;do
        f="$out/$n-$slots.csv"
        if test -s "$f";then continue;fi
        echo "$(date -u +%FT%TZ) $f"
        head -n "$n" "$out/input.tsv" >"$out/current.tsv"
        timeout 900 "$engine" "$slots" 3 cpu negamax128 counter128 shared128 estimate128 even128 scout128 scoutMin128 scoutSkip128 queueReserve192 <"$out/current.tsv" >"$f.part"
        awk -F, -v n="$n" 'NR>1 {
            if(length($9)!=n)exit 1
            for(i=1;i<=n;i++){
                v=substr($9,i,1)
                if(v=="?") continue
                if(v !~ /^[WL]$/ || (a[i] && a[i]!=v))exit 1
                a[i]=v
            }
        }END{if(NR!=41)exit 1}' "$f.part"
        mv "$f.part" "$f"
    done
done
echo "Complete $(date -u +%FT%TZ)"
