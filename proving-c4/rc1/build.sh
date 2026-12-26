#!/usr/bin/env bash
set -euo pipefail
d=${OUT:-build/rc1}
mkdir -p "$d"
s=bench/hard-search
sed -e '/^struct Discount : Dag {/i #include "select.hpp"' \
    -e '/^struct Discount : Dag {/a\  U width = getenv("WIDTH") ? std::stoul(getenv("WIDTH")) : 0;' \
    -e '/permute(b, moves);/a\      offersFirst(b, moves, target, width);' \
    "$s/discount.cpp" >"$d/select.cpp"
test "$(grep -c 'offersFirst(b,' "$d/select.cpp")" = 2
"${CXX:-c++}" -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$s" -Iproving-c4/rc1 \
  -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE -DANTICHESS_MIXED_TT \
  "$d/select.cpp" -o "$d/select"
"$d/select" --test
