#!/usr/bin/env bash
set -euo pipefail
f=bench/frontier/b43
d=build/b43
bash "$f/replay.sh"
bash bench/cross-check/fetch.sh
cargo build --locked --release --manifest-path "$f/Cargo.toml" --target-dir "$d/target"
mkdir -p "$d/tables"
base=https://tablebase.lichess.ovh/tables/antichess
while read -r digest file;do
 [[ $file =~ ^[KQRBNP]+v[KQRBNP]+\.[gs]tb[wz]$ ]]
 if [[ ! -s $d/tables/$file ]];then
   part=pawnless
   if [[ $file == *.gtb? ]];then part=giveaway;fi
   curl -fsS --retry 2 --remove-on-error "$base/2-3-4-5-$part/$file" -o "$d/tables/$file"
 fi
done <"$f/boundary.sha256"
(cd "$d/tables";sha256sum -c ../../../"$f/boundary.sha256" >/dev/null)
for n in 14 15 23;do
 case $n in
 14) export BOUNDARY=4 PREFIX=14;;
 15) export BOUNDARY=5 PREFIX=8;;
 23) export BOUNDARY=5 PREFIX=12;;
 esac
 fen=$(cut -f2 "$d/fix$n.tsv")
 "$d/target/release/strategy" "$fen" build/cross-check/tables "$d/tables" >"$d/new.dag"
 "$d/check" "$fen" "$d/new.dag"
 gzip -dc "$f/proofs/$n.dag.gz" |cmp - "$d/new.dag"
done
