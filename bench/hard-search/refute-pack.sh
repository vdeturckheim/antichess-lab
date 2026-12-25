#!/usr/bin/env bash
# Re-verify every publishable tree before archiving. Uses GNU tar.
set -euo pipefail
mode=${1:-refute}
[[ $mode == refute || $mode == counter ]]
base=build/$mode
awk -F, 'NR>1 && ($5=="win" || $5=="loss"){print $1 ".json"}' "$base/results.csv" >"$base/include"
while IFS=, read -r id index moves fen outcome nodes rest;do
  case "$outcome" in
    win|loss)
      diff <(echo "$outcome,$nodes") <(build/replay "$fen" "$base/$id.json");;
  esac
done <"$base/results.csv"
tar -C "$base" --mtime=@0 --owner=0 --group=0 --numeric-owner -cf - -T "$base/include" |gzip -n -9 >"$base.tar.gz"
