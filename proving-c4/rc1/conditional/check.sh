#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash verify.sh
d=../../build/rc1-conditional
mkdir -p "$d"
file=${TABLE:-$d/BNPPvPP.gtbw}
if [[ ! -e $file ]];then
  curl -fsSL --retry 2 https://tablebase.lichess.ovh/tables/antichess/6-giveaway/BNPPvPP.gtbw -o "$file"
fi
echo "9c5aedfd96585f247200e8ea7e8ffcfd39f67c6013b5afda41743b4dd6314e4a  $file" | sha256sum -c -
cargo run --bin rc1-probe --locked --release --manifest-path conditional/Cargo.toml --target-dir "$d/target" -- "$file" | LC_ALL=C sort >"$d/leaves.txt"
diff -u conditional/leaves.txt "$d/leaves.txt"
