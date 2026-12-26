#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash promotions/verify.sh
d=../../build/rc1-conditional
mkdir -p "$d"
file=${KING_TABLE:-$d/BNPPvKP.gtbw}
if [[ ! -e $file ]];then
  curl -fsSL --retry 2 https://tablebase.lichess.ovh/tables/antichess/6-giveaway/BNPPvKP.gtbw -o "$file"
fi
echo "38caf44b12fa15cf22c3c99c9c83a44d519b902492b96cb7a6988523eecae627  $file" | sha256sum -c -
cargo run --locked --release --bin promotion-check --manifest-path conditional/Cargo.toml --target-dir "$d/target" -- "$file"
