#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
:>checked
awk '$10==1{print $1}' raw |cmp - <(cut -f1 proofs)
# Identical roots can finish in several trials. Verify each independently.
awk '{print >("single." NR);close("single." NR)}' proofs
for i in $(seq 1 "$(wc -l <proofs)");do
    "$w/check" <"single.$i" >current
    "$w/bits" <"single.$i" |cmp - current
    cat current >>checked
done
zstd -q -8 -c proofs >proofs.zst
cat checked times
touch DONE
