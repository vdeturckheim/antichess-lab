#!/usr/bin/env bash
set -euo pipefail
d=${1:-build/displacement}
bash bench/fairy/white.sh "$d"
# Same stream format and specialization as bench/knight/white-pool.sh.
# In partial graphs, infinity means no witness. Never encode those nodes.
sed -n '/^#include "seed.hpp"/,/^};/p' bench/hard-search/fuse.cpp |
  sed 's/graft::tag/graft::whiteTag/;s/require(n.cost < inf \&\& n.win == bool(n.pos.side));/if (n.cost == inf) continue; require(n.win == !bool(n.pos.side));/; /Id at = entries/i\
      if (pool[i].cost == inf) continue;
' >"$d/pack-white.hpp"
c++ -std=c++23 -O3 -I"$d" -Ibench/hard-search bench/displacement/test.cpp -o "$d/test"
