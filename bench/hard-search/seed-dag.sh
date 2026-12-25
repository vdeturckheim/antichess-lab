#!/usr/bin/env bash
# Freeze exactly which completed strategies were available to later searches.
set -euo pipefail
s=bench/hard-search
mkdir -p build/contest
if [[ ${1:-d2d3} == d2d3 || ! -x build/contest/seeded ]];then
c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -DHARD_SEED "$s/discount.cpp" -o build/contest/seeded
build/contest/seeded --test
sed 's@build/graft@build/contest/seeded@g' "$s/smoke-pool.sh" | DISCOUNT=1 bash
sed 's@build/graft@build/contest/seeded@g' "$s/smoke-pool.sh" | DISCOUNT=1 REPACK=1 bash
fi
key=${1:-d2d3}
bits=23
if [[ $key == union || $key == refreshed ]]; then
  root=$(sed -n 5p tests/harder.fen)
  bits=24
else
  root=$(build/paths fen "$(sed -n 5p tests/harder.fen)" c7c5 b4c5 a7a5 c5c6 b8c6 "$key")
fi
gzip -dc "$s/joins/seed-$key.plan.gz" |while read -r file path;do
  [[ $file == '?' ]] && continue
  read -r -a moves <<<"$path"
  fen=$(build/paths fen "$root" "${moves[@]}")
  printf '%s\t%s\n' "$file" "$fen"
done |build/import "$bits" "build/dag-seed-$key.bin"
