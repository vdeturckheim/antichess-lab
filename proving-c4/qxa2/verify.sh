#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash bench/swiss/verify.sh
tar -xzf bench/bishop/proofs.tar.gz -C "$tmp"
"${CXX:-c++}" -std=c++23 -O3 proving-c4/qxa2/bridge.cpp -o "$tmp/bridge"
(cd "$tmp" && ./bridge)
bash proving-c4/a6/verify.sh
bash proving-c4/fourteen/verify.sh
bash proving-c4/fifteen/white/verify.sh
grep -q '^e4e5,white,win-if-wdl,' proving-c4/fifteen/white/results.csv
echo 'White wins after 5...Qxa2 with 6.Rxa2 under the checked table values.'
