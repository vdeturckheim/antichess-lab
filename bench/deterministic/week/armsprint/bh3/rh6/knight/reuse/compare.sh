#!/usr/bin/env bash
# Compare exact board identities and the decisions on their intersection.
# Supply the output from replay.sh. This diagnostic cannot certify a result.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: compare.sh REPLAY_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
r=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$d/../overlap.sh" tool >baseline
cmp baseline "$d/../overlap.tsv"
target=$(cut -f1 "$d/cold.sign")
donor=$(cut -f1 "$d/donor.sign")
for m in cold warm;do
  "$r/ranks" encode white "$target" <"$r/$m/1.dag" >"$m.ranks"
done
cat cold.ranks warm.ranks | ./tool/overlap "$target" "$target" >/dev/null 2>same-root
{ zstd -qdc "$d/../../../king/wins/a7a6d7c8n.zst";cat warm.ranks; } |
   ./tool/overlap "$donor" "$target" >/dev/null 2>donor-warm
cat same-root donor-warm
