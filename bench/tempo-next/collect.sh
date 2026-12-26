#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$1
out=$2
mkdir -p "$out/proofs"
(
  echo material,LL,LD,LW,DL,DD,DW,WL,WD,WW
  awk -F, 'NF==10' "$d"/rows/*.csv
) >"$out/counts.csv"
(
  echo material,kind,depth,boards,first_id
  awk -F, 'NF==8' "$d"/rows/*.csv |cut -d, -f1-5
) >"$out/spectrum.csv"
(
  echo material,kind,id,boards,placement,white_plies,black_plies
  awk -F, '$2=="LL"&&$6>=53&&$7>=53||$2=="WW"&&$6>=94&&$7>=94' "$d"/crit/*.csv
) >"$out/records.csv"
(
  echo key,rule,result,plies,nonterminal_states,decisions,edges,line
  cat "$d"/*.proof
) >"$out/proofs.csv"
cp "$d"/proofs/*.dag.gz "$out/proofs/"
cp "$d/all.delta" "$out/changes.csv"
cp "$d/trace.csv" "$out/"
"$d/audit" "$out" "${BASE:-bench}/five/results" "${BASE:-bench}/endgame-study" >"$out/summary.csv"
