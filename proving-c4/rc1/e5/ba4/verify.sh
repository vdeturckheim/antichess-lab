#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export LC_ALL=C
"${CXX:-c++}" -O3 -std=c++23 replay.cpp -o "$tmp/replay"
"$tmp/replay" "$tmp/ba4" >"$tmp/results" 2>"$tmp/leaves"
diff -u results.csv "$tmp/results"
diff -u ba4.csv "$tmp/ba4"
sort -u "$tmp/leaves" |diff -u frontier.tsv -
mkdir "$tmp/tables"
while read -r sum name;do
  [[ "$name" =~ ^([KQRBNP]+v[KQRBNP]+)\.(gtbw|stbw)$ ]] || exit 1
  cls=${BASH_REMATCH[1]}
  if [[ -n "${ANTICHESS_TABLES:-}" ]];then
    ln -s "$ANTICHESS_TABLES/$name" "$tmp/tables/$name"
  else
    dir=2-3-4-5-giveaway
    if [[ "$name" == *.stbw ]];then dir=2-3-4-5-pawnless;elif [[ ${#cls} == 7 ]];then dir=6-giveaway;fi
    curl -fsSL --retry 3 "https://tablebase.lichess.ovh/tables/antichess/$dir/$name" -o "$tmp/tables/$name"
  fi
done <SHA256SUMS
(cd "$tmp/tables";if command -v sha256sum >/dev/null;then sha256sum -c -;else shasum -a 256 -c -;fi)<SHA256SUMS
CARGO_TARGET_DIR="$tmp/target" cargo run --manifest-path ../../h4/Cargo.toml --locked --release --quiet -- "$tmp/tables" >"$tmp/wdl"
diff -u wdl.tsv "$tmp/wdl"
cat results.csv
