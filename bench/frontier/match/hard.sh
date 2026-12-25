#!/usr/bin/env bash
set -euo pipefail
m=bench/frontier/match
case ${1:-replay} in
replay)
 tmp=$(mktemp -d)
 trap 'rm -rf "$tmp"' EXIT
 tar -xzf "$m/deeper.tar.gz" -C "$tmp"
 while IFS=, read -r n result size rest;do
   [[ $result == win ]] || continue
   fen=$(sed -n "${n}p" "$m/choke.tsv"|cut -f2)
   test "$(build/replay "$fen" "$tmp/$n.json")" = "$result,$size"
   echo "$n $result $size"
 done <"$m/deeper.csv"
 ;;
device)
 export OMP_NUM_THREADS=20
 /usr/bin/time -f '%e %M' -o build/match/choke.wall build/match/batch 30000000 3 \
   pressure material128 scoutPressureMinMaterial128 negamax128 cpu <"$m/choke.tsv" >build/match/choke.csv
 ;;
cpu)
 COMPACT=build/frontier/wide RESET_LAYER=1 BLACK_DEPTH=23 TARGET_COLOR=black \
   bash bench/frontier/deep.sh redo-hard 108000000 6 10 2 "$m/choke.tsv"
 ;;
*) exit 1;;
esac
