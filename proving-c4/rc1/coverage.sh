#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash nh1/verify.sh
BRANCH=h5 bash e5/tables.sh
BLACK=1 bash e5/tables.sh
bash h4/verify.sh
"${CXX:-c++}" -std=c++23 -O3 coverage.cpp -o "$tmp/coverage"
"$tmp/coverage"
