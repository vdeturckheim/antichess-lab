#!/usr/bin/env bash
# Generate a local variant only. No code or cache in the solver tree is overwritten.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../../.." && pwd)
out=$(realpath -m "$1")
mkdir -- "$out"
bash "$p/../../cpu/relative.sh" "$out/gen"
awk '
  /n.pn = b.turn \? 0 : infinity;/ {sub(/b.turn \?/,"(U(b.turn)==target) ?");pn++}
  /n.dn = b.turn \? infinity : 0;/ {sub(/b.turn \?/,"(U(b.turn)==target) ?");dn++}
  /if \(c.target != 1\)/ {getline; if(!/only Black strategy pools/)exit 2;guard++;next}
  /c.pool.open\(path\);/ {sub(/c.pool.open\(path\)/,"c.pool.open(path,c.target==1)");helper++}
  {print}
  END{if(pn!=1||dn!=1||guard!=1||helper!=1)exit 1}
' "$out/gen/weighted.cpp" >"$out/dual.cpp"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search")
"${cc[@]}" -DHARD_SEED -DHARD_SHORTCUT -DORDER_ROOT "$out/dual.cpp" -o "$out/solve"
"${cc[@]}" "$repo/bench/hard-search/import.cpp" -o "$out/import"
"${cc[@]}" "$repo/bench/cluster/critical/campaign/audit.cpp" -o "$out/audit"
