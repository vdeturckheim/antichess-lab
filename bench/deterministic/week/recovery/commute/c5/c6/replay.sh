#!/usr/bin/env bash
# Verify the complete history without making any tablebase calls.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh POLICY_BIN NEW_DIRECTORY" >&2; exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
s=$(realpath "$1")
mkdir "$2"
cd "$2"
k=$(cat "$d/../history")
printf '%s\n' "${k%f8g7}a7a3b1a3c7c6" |cmp - "$d/history"
k=$(cat "$d/history")
zstd -qdc "$d/policy.zst" >policy
for engine in bits mail; do
    "$s/$engine" "$k" <policy >"$engine.result"
    cmp "$d/stats" "$engine.result"
done
echo '16...Ra3 17.Nxa3 c6, White non-loss'
cat mail.result
