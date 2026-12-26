#!/usr/bin/env bash
# Run from a clean checkout. Keep derived files separate from other searches.
set -euo pipefail
cd "$(dirname "$0")/../.."
r=proving-c4/priority
d=build/c4root
mkdir -p "$d" build/knight
s=bench/hard-search
flags=(-std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -I"$s" -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE -DANTICHESS_MIXED_TT)
bash bench/knight/white-dag.sh
c++ "${flags[@]}" "$s/discount.cpp" -o "$d/mixblack"
c++ "${flags[@]}" build/knight/discount.cpp -o "$d/mixwhite"
c++ -std=c++23 -O3 "$s/check-dag.cpp" -o "$d/dagcheck"
c++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$d/expand"
sed '8d' bench/c4root/d6.tsv | "$d/expand" >"$d/duelW.tsv"
tail -3 "$d/duelW.tsv" | "$d/expand" >"$d/slowW.tsv"
for t in probe duel fast slow;do
  case $t in
    probe) cp "$d/duelW.tsv" "$d/probeW.tsv";cap=900000;;
    fast) cp "$d/slowW.tsv" "$d/fastW.tsv";cap=900000;;
    duel) cap=61000000;;
    slow) cap=86000000;;
  esac
  cp "$d/${t}W.tsv" "$d/${t}B.tsv"
  slack=2
  if [[ $t = fast || $t = slow ]];then slack=3;fi
  bash "$r/wave.sh" "${t}B" 0 "$cap" 5 "$slack" 24 "${JOBS:-4}" black
  bash "$r/wave.sh" "${t}W" 7 "$cap" 5 2 29 "${JOBS:-4}" white
done
bash "$r/export.sh" probe duel >"$d/train.csv"
bash "$r/export.sh" fast slow >"$d/test.csv"
