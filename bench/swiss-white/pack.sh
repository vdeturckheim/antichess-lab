#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
# Reuse the canonical wave packer with the extra White DAG record type.
sed -e 's/graph|win|loss/graph|whitegraph|win|loss/' \
    -e 's/\$5=="graph"/\$5~\/graph$\//' -e 's/gzip -n9/gzip -n6/g' \
    bench/openhunt/pack.sh > "$d/swiss-pack"
bash "$d/swiss-pack" swiss $(printf 'sw%s ' {1..38})
cp "$d/swiss"/{trials.csv.gz,certificates.tsv,proofs.tar.gz} bench/swiss-white/
