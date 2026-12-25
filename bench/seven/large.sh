#!/usr/bin/env bash
# Use the n=6 ranks as the capture boundary. Reserve ample GB10 RAM
# and local disk for staging and the compressed archive.
set -euo pipefail
p=$1
[[ "$p" =~ ^[NBRQK]{2}$ ]]
d=build/seven
src=$d/data/$p
root=$d/large/$p
mkdir -p "$root" build/five
exec 9>build/five/worker.lock
flock 9
[[ ! -s "$root.csv" ]] || exit 0
test "$(df -Pk . | awk 'END{print $4}')" -gt 93000000
test "$(awk '/MemAvailable:/{print $2}' /proc/meminfo)" -gt 72000000
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
a=${p:0:1} b=${p:1:1}
prev=$a$a$a$a$a${a}v$b
full=$a$prev
for file in "$src"/*.i16.zst;do
 zstd -dfq "$file" -o "$root/$(basename "$file" .zst)"
done
(cd "$root";sha256sum --check --status "../../data/$p.sha256")
echo "$OMP_NUM_THREADS" >"$root.log"
"$d/eight" "$p" 7 "$root/$prev.i16" "$root/$full.i16" >"$root.tmp" 2>>"$root.log"
test "$(wc -l <"$root.tmp")" -eq 2
(
 cd "$root"
 sha256sum "$full.i16" >"../$p.sha256"
 zstd -T5 -3fq "$full.i16" -o "$full.i16.zst"
 zstd -dc "$full.i16.zst"|cmp - "$full.i16"
)
while IFS=, read -r name turn w dcount l plies result fen;do
  line=$("${ATLAS:-target/release/atlas}" single "$root" "$fen")
  [[ "$line" == "$name unclocked=$result plies=$plies "* ]]
  printf '%s\t%s\t%s\t%s\n' "$name" "$turn" "$fen" "$line"
done <"$root.tmp" >"$root.tsv"
while IFS=$'\t' read -r mat fen label rest;do
  [[ "$mat" == "$full" ]] || continue
  line=$("${ATLAS:-target/release/atlas}" single "$root" "$fen")
  printf '%s\t%s\t%s\t%s\n' "$mat" "$fen" "$label" "$line"
done <bench/seven/eight.tsv >"$root.samples"
if [[ -x $d/export && -x $d/check ]];then
  fen=$(awk -F'\t' -v m="$full" '$1==m&&$3=="unknown"{print $2}' bench/seven/eight.tsv)
  test -n "$fen"
  if ! grep -q 'unclocked=draw' "$root.samples";then
    (ulimit -v 74000000
     "$d/export" "$root" "$fen" dag >"$root.dag" 2>"$root.export"
     "$d/check" "$fen" "$root.dag" >"$root.check"
     gzip -c "$root.dag" >"$root.dag.gz"
     rm "$root.dag")
  fi
fi
rm "$root"/*.i16
mv "$root.tmp" "$root.csv"
