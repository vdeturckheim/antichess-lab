#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
d=${TABLES:-../../../build/e5-wdl}
mkdir -p "$d" "$tmp/tables"
d=$(cd "$d" && pwd)
setdir=.
mode=--from-nxc1
if [[ ${BLACK:-0} == 1 ]]; then setdir=black; mode=--black-from-nxc1; fi
case ${BRANCH:-} in
  direct) setdir=../direct; mode=--black-from-nxc1 ;;
  response) setdir=../direct/white; mode=--from-nxc1 ;;
  h5) setdir=../h5/black; mode=--black-from-nxc1 ;;
esac
while read -r sum f; do
  material=${f%.gtbw}
  sub=2-3-4-5-giveaway
  if (( ${#material} == 7 )); then sub=6-giveaway; fi
  if [[ $f == *.stbw ]]; then sub=2-3-4-5-pawnless; fi
  if [[ ! -e $d/$f ]]; then
    curl -fsSL --retry 2 "https://tablebase.lichess.ovh/tables/antichess/$sub/$f" -o "$tmp/download"
    echo "$sum  $tmp/download" | sha256sum -c -
    mv "$tmp/download" "$d/$f"
  fi
  ln -s "$d/$f" "$tmp/tables/$f"
done <"$setdir/SHA256SUMS"
(cd "$tmp/tables" && sha256sum -c -) <"$setdir/SHA256SUMS"
target=../../../build/h5-rust
cargo build --release --locked --manifest-path ../conditional/Cargo.toml --target-dir "$target" --bin h5-check --bin h5-search
for f in "$setdir"/*.gz;do name=${f##*/}; gzip -dc "$f" >"$tmp/${name%.gz}.txt";done
cp "$setdir/table.list" "$tmp/"
bin=$(realpath "$target/release/h5-check")
(cd "$tmp" && "$bin" "$mode" tables) >"$tmp/results"
diff -u "$setdir/table.csv" "$tmp/results"
