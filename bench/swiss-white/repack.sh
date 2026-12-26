#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
mkdir -p "$d"
sed 's/unset REPACK /export REPACK=1;unset /' "$wave" >"$d/swiss-wave"
chmod +x "$d/swiss-wave"
awk -F, '$5=="rejected"||($1=="sw16"&&$2==8){print $4}' "$d"/sw{12,16}/data | MOVE_ORDER=0 DEPTH=20 "$d/swiss-wave" sw20 218000000 22 8 2 white
