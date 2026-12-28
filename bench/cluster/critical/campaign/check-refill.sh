#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -std=c++20 -O3 "$(dirname "$0")/refill.cpp" -o "$tmp/refill"
cd "$tmp"
mkdir -p waves/{1,5,6,9}
touch waves/{1,5,6}/complete
printf 'xa2a4\told\n' >waves/1/deep
printf 'xb2b4\trecent\n' >waves/5/deep
printf 'xc2c4\tother-mode\n' >waves/6/deep
printf 'xd2d4\tincomplete\n' >waves/9/deep
cat waves/{1,5,6,9}/deep >ranked
printf 'xe2e4\tfresh\nxf2f4\tfresh\n' >todo.tsv
./refill 1 69 todo.tsv <ranked >out
diff <(cut -f2 out) <(printf 'old\nother-mode\nincomplete\nfresh\n')
./refill 1 69 /dev/null <ranked >out
diff <(sort out) <(sort ranked)
echo 'refill checks passed'
