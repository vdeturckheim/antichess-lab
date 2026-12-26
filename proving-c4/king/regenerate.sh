#!/usr/bin/env bash
# Optional Linux regeneration. Only local hints and the final move streams
# are used in graph minimization and final verification, respectively.
set -euo pipefail
cd "$(dirname "$0")/../.."
s=proving-c4/king
d=build/king
t="$d/tables"
mkdir -p "$t"
while read -r digest name;do
  [[ $name =~ ^[KQRBNP]+v[KQRBNP]+\.[gs]tb[wz]$ ]]
  if [[ $name == *.gtb? ]];then part=giveaway;else part=pawnless;fi
  if [[ ! -f $t/$name ]];then
    curl --fail --silent --show-error --retry 2 \
      "https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-$part/$name" -o "$t/$name.part"
    mv "$t/$name.part" "$t/$name"
  fi
  echo "$digest  $t/$name" | md5sum -c -
done < "$s/tables.md5"
# Reuse the existing pinned Shakmaty toolchain in an isolated package.
sed '/^\[\[bin\]\]/,$d' bench/cross-check/Cargo.toml >"$d/Cargo.toml"
printf '[[bin]]\nname = "check-five"\npath = "offer.rs"\n' >>"$d/Cargo.toml"
sed -n '/^\[dependencies\]/,$p' bench/cross-check/Cargo.toml >>"$d/Cargo.toml"
cp bench/cross-check/Cargo.lock "$s/offer.rs" "$d/"
cargo build --locked --release --manifest-path "$d/Cargo.toml" --target-dir "$d/target"
sed 's/using Cost = uint64_t;/using Cost = __uint128_t;/;s/require(cost < inf - n.sum);/if (cost >= inf - n.sum) continue;/' \
  bench/frontier/merge.cpp >"$d/wide.hpp"
"${CXX:-c++}" -O3 -std=c++23 -I"$d" "$s/induce.cpp" -o "$d/induce"
for f in 7r 6r1;do
  name=h4
  if [[ $f == 6r1 ]];then name=g4;fi
  fen="K4k1r/7p/8/8/$f/8/8/8 b - - 0 28"
  "$d/target/release/check-five" "$fen" "$t" | "$d/induce" "$fen" >"$d/$name.dag"
  cmp "$d/$name.dag" "$s/rook-$name.dag"
done
bash "$s/verify.sh"
