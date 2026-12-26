#!/usr/bin/env bash
set -euo pipefail
d=build/hunt
out="$d/qxd2"
s=bench/openhunt
q=bench/qxd2
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
AUDIT=1 "$q/run.sh"
"$q/assemble.sh" 40 48
waves=$(awk -F'wave.sh" ' 'NF>1{split($2,x," ");print x[1]}' "$q/run.sh")
"$s/pack.sh" qxd2 $waves
prefix=$(sed -n '95p' "$d/q5next/list"|cut -d' ' -f2-)
fen=$(build/paths fen "$start" $prefix)
nodes=$(build/replay "$fen" "$d/nc6.json"|cut -d, -f2)
printf 'nc6.json\twhite\t%s\t%s\n' "$nodes" "$prefix" >>"$out/certificates.tsv"
cut -f1 "$out/certificates.tsv" |
  tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T - |
  gzip -n9 >"$out/proofs.tar.gz"
"$s/replay.sh" "$out"
