#!/usr/bin/env bash
# Serialize waves on one system, allowing parallel tasks inside each wave.
set -euo pipefail
s=bench/swiss-white
bench/openhunt/build.sh
for name in roots split ba3 deep:{5..7} counter:{8..9} turn:{10..12} defer tactical:{14..15} qc7:{16..17} promotion:{18..19} repack queen white-dag rush:{23..24} forcing:{25..27} end:{28..30} final:{31..33} last:{34..35} h1:{36..38};do
  IFS=: read -r script arg <<<"$name"
  "$s/$script.sh" "$arg"
done
"$s/pack.sh"
"$s/replay.sh"
