#!/usr/bin/env bash
# Collect the two independent scans and selected record families.
set -euo pipefail
export LC_ALL=C
raw=$1
out=$2
base=${CENSUS:-bench/seven}
mkdir -p "$out/certs"
diff <(sort "$raw"/??.sha) <(sort "$base"/{results,large}/tables.sha256)
(
  echo material,LL,LD,LW,DL,DD,DW,WL,WD,WW
  awk -F, '$2 ~ /^[0-9]+$/' "$raw"/??.csv
) >"$out/counts.csv"
(
  echo material,kind,min_depth,boards_at_max,first_id,board,w_plies,w_line,b_plies,b_line
  awk -F, '$2=="LL"||$2=="WW"' "$raw"/??.csv
) >"$out/examples.csv"
(
  echo material,kind,min_depth,boards,first_id
  cat "$raw"/??.hist
) >"$out/spectrum.csv"
(
  echo family,plies,legal_edges
  cat "$raw"/??.report
) >"$out/checks.csv"
(
  echo material,kind,id,multiplicity,board,w_plies,b_plies,w_legal,w_must_capture,b_legal,b_must_capture
  awk -F, '$2=="WW"||$1=="KKKvR"' "$raw"/{KKKvR,KKKKvR,NNNNNNvK,NNNNNNNvB,NNNNNNNvK}.groups
) >"$out/orbits.csv"
(
  echo material,id,side,outcome,tree_nodes,unique_nodes,choices,depth
  tail -n+2 "$out/orbits.csv" | while IFS=, read -r m kind id rest;do
    for side in w b;do
      grep "^$m,$id,$side," "$raw/$m.proofs"
      cp "$raw/certs/$m-$id-$side.dag.gz" "$out/certs/"
    done
  done
) >"$out/proofs.csv"
cp "$raw/switches.csv" "$out/"
"$raw/report" "$out" "$base" >"$out/summary.csv"
