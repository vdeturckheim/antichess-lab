#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
bash bench/c4root/bridge/replay.sh
bash proving-c4/nxa6/verify.sh
bash proving-c4/nxa6/rook/verify.sh
cd proving-c4/rc1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash nh1/verify.sh
bash e5/ba4/verify.sh
bash h4/verify.sh
bash h5/rc8/verify.sh
"${CXX:-c++}" -std=c++23 -O3 coverage.cpp -o "$tmp/coverage"
"$tmp/coverage"
echo '15.Rb3 loses to 15...axb3, conditional on the public WDL values'
