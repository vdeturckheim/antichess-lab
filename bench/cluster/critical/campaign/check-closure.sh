#!/usr/bin/env bash
# Synthetic ranking fixtures only. No game result is inferred here.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++20 "$(dirname "$0")/attack.cpp" -o "$tmp/attack"
cd "$tmp"
touch estimates
# Five forced ancestors versus five wide ones in the same seed.
for key in x xa2a3 xa2a3a7a6 xa2a3a7a6b2b3 xa2a3a7a6b2b3b7b6 xc2c3 xc2c3c7c6 xc2c3c7c6d2d3 xc2c3c7c6d2d3d7d6; do
  open=10
  if [[ $key == xa* ]];then open=1;fi
  printf '%s\t0\t%d\t10\t0\t\t%s\n' "$key" "$open" "$key" >>latest.tsv
done
printf 'xc2c3c7c6d2d3d7d6e2e3\twide\nxa2a3a7a6b2b3b7b6e2e3\tforced\n' >children.tsv
for wave in 1 20 300;do
  [[ $(CLOSURE=1 ./attack 1 "$wave" 1 estimates children.tsv unused | cut -f2) == forced ]]
done
# Repeated failed visits must eventually move work off a stuck path.
awk '{print $1"\t0\t10\t10\t0\t\t"$2}' children.tsv >>latest.tsv
for i in {1..20};do echo 'xa2a3a7a6b2b3b7b6e2e3 2 2 10 0';done >estimates
cp children.tsv todo.tsv
[[ $(CLOSURE=1 ./attack 1 20 1 estimates todo.tsv unused |cut -f2) == wide ]]
echo 'closure ranking passed'
