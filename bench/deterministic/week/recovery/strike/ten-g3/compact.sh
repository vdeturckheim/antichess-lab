#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
d=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
zstd -qdc "$p/proofs.zst"|awk 'NR==1' >"$out/tree"
k=$(cut -f1 "$out/tree")
printf '%s\t1\n' "$k" >"$out/manifest"
JOIN_SELECT=1 "$d/join" "$k" "$out/manifest" "$out/tree" "$out/dag" >"$out/gaps"
test ! -s "$out/gaps"
for tool in verify verifybits;do
  "$d/$tool" "$out/dag" <"$out/manifest" |cmp - "$p/dag.sign"
done
cat "$p/dag.sign"
