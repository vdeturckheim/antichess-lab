#!/usr/bin/env bash
# Import only paired trials with full rank agreement and reference hashes.
set -euo pipefail
export LC_ALL=C
d=build/paired7
r=bench/seven/results
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
echo 'pair,trial,threads,order,solver,material,rounds,slots,solve_s,verify_s,process_s,process_kib' >"$tmp"
for pair in "$@"; do
 for trial in 1 2 3; do
  t=$d/$pair-$trial
  read -r threads first second <"$t.ok"
  test "$(wc -l <"$t.sha256")" -eq 6
  test "$(grep -Fxf "$t.sha256" "$r/tables.sha256"|wc -l)" -eq 6
  cmp "$t-cpu.csv" "$t-solve.csv"
  test "$(grep -Fxf "$t-cpu.csv" "$r/results.csv"|wc -l)" -eq 12
  for run in "$first" "$second"; do
    impl=cpu
    [[ $run == solve ]] && impl=gpu
    wall=$(cat "$t-$run.time")
    awk -v prefix="$pair,$trial,$threads,$first-$second,$impl" -v wall="$wall" -v impl="$impl" '
    BEGIN {OFS=","}
    NF!=5 || $2!~/^rounds=/ || index($3,impl "_s=")!=1 || $4!~/^verify_s=/ || $5!~/^entries=/ {exit 1}
    {for(i=2;i<=5;i++) sub(/^[^=]*=/,"",$i)
     print prefix,$1,$2,$5,$3,$4,wall}
    END {if(NR!=6) exit 1}' "$t-$run.log" >>"$tmp"
  done
 done
done
test "$#" -gt 0
cp "$tmp" "$r/matched.csv"
