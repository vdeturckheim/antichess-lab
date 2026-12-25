#!/usr/bin/env bash
# Verify the requested ranks. Run from the repo root.
set -euo pipefail
export dir=$1
export work=$2
cut -d' ' -f1 "$work/queries" | LC_ALL=C sort -u | xargs -P "${JOBS:-1}" -n1 bash -c '
  set -euo pipefail
  m=$1
  file="$dir/$m.i16"
  if [[ ! -s "$file" ]];then
    zstd -dfqc "$file.zst" >"$work/$m.raw"
    file="$work/$m.raw"
  fi
  expected=$(grep "  $m[.]i16$" bench/five/results/tables.sha256 |cut -d" " -f1)
  test "$(sha256sum "$file"|cut -d" " -f1)" = "$expected"
  grep "^$m " "$work/queries" |cut -d" " -f2-3|"$work/pair-check" --leaves "$file"
  if [[ -f "$work/$m.raw" ]]; then unlink "$work/$m.raw"; fi
  echo "$m verified"
' _
