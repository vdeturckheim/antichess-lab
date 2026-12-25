#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../../../.."
export LC_ALL=C
base=bench/pawn/captures
s=$base/sheltered
src=$s/exact
d=build/cross-check
export CARGO_TARGET_DIR=$d/shelter-bin
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
awk -F, -f "$src/table.awk" "$base/six.csv" "$base/mixed.csv" "$src/extra.csv" |cmp - "$src/ordered.csv"
# Both checkers take a full grid. Supplement the six missing codes with
# the earlier minimum FENs only inside the temporary verification input.
awk -F, 'NR==FNR{if(FNR>1)r[$1]=$0;next}
 FNR==1{print;next}
 $1 in r{print r[$1];next}
 {if($4!=3)exit 1;print;gaps++}END{if(gaps!=6)exit 1}' "$src/ordered.csv" "$s/ordered.csv" >"$work/grid"
"${CXX:-c++}" -std=c++23 -O3 "$s/check.cpp" -o "$work/geometry"
gzip -dc "$s/five.csv.gz" |"$work/geometry" "$work/grid" >/dev/null
if [[ ${1:-} == --public ]];then
  bash "$s/reproduce.sh" --ordered
  "$CARGO_TARGET_DIR/release/ordered" "$d/tables" "$d/tables6" "$d/mixed" "$work/grid"
  tail -n +2 "$src/extra.csv" | "$CARGO_TARGET_DIR/release/prefix" "$d" >"$work/proofs"
  grep -v , "$work/proofs" >"$work/moves"
  gzip -dc "$src/extra.uci.gz" | cmp - "$work/moves"
  exit 0
fi
"${CXX:-c++}" -std=c++23 -O3 "$base/pair-check.cpp" -o "$work/pair-check"
gzip -dc "$src/extra.uci.gz" |"$work/pair-check" "$src/extra.csv" >"$work/queries"
if [[ $# == 0 ]];then
  cut -d' ' -f1 "$work/queries"|uniq
  echo 'Supply Atlas 5 ranks to check the leaves.' >&2
  exit 0
fi
bash "$s/leaves.sh" "$1" "$work" >"$work/verified"
test "$(wc -l <"$work/verified")" -eq 104
echo 'Validated 17,107 distinct five-piece leaves'
