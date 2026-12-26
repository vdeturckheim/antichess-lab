#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -std=c++23 -O3 verify.cpp -o "$tmp/verify"
"$tmp/verify" | tee "$tmp/replay.csv"
diff -u replay.csv "$tmp/replay.csv"
"${CXX:-c++}" -std=c++23 -O3 ../../bench/hard-search/fuse.cpp -o "$tmp/fuse"
tar xzf seed.tar.gz -C "$tmp"
sed "s@^@$tmp/@" seed.list | "$tmp/fuse" 'r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20' 16 "$tmp/index"
