#!/usr/bin/env bash
# Generate both strategy DAGs per record orbit. Files in the staging
# directory are the previously hash-checked signed tables.
set -euo pipefail
out=$1
ranks=$2
groups=$3
mkdir -p "$out/certs"
while IFS=, read -r material kind row multiplicity board wd bd rest; do
  for side in w b; do
    id="$material-$row-$side"
    fen="$board $side - - 0 1"
    "$out/export" "$ranks" "$fen" dag >"$out/$id.dag" 2>"$out/$id.log"
    result=$("$out/check" "$fen" "$out/$id.dag")
    expected=loss
    [[ "$kind" == WW ]] && expected=win
    depth=$wd
    [[ "$side" == b ]] && depth=$bd
    [[ "${result%%,*}" == "$expected" && "${result##*,}" == "$depth" ]]
    gzip -n -9c "$out/$id.dag" >"$out/certs/$id.dag.gz"
    rm "$out/$id.dag"
    printf '%s,%s,%s,%s\n' "$material" "$row" "$side" "$result"
  done
done < "$groups"
