#!/usr/bin/env bash
# Verify n=1..6 in order. Keep lossless ranks, verify the archive, and
# independently follow both maximum witnesses before checkpointing.
set -euo pipefail
pair=$1
[[ "$pair" =~ ^[NBRQK]{2}$ ]]
d=build/seven
base=$d/data/$pair
mkdir -p "$base" build/five
exec 9>build/five/worker.lock
flock 9
[[ ! -s "$base.csv" ]] || exit 0
test "$(df -Pk . | awk 'END{print $4}')" -gt 17500000
test "$(awk '/MemAvailable:/{print $2}' /proc/meminfo)" -gt 34000000
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
echo "$OMP_NUM_THREADS" >"$base.log"
"$d/solve" "$pair" 6 "$base" >"$base.tmp" 2>>"$base.log"
test "$(wc -l <"$base.tmp")" -eq 12
(
 cd "$base"
 sha256sum *.i16 >../"$pair.sha256"
 for file in *.i16;do
   zstd -T3 -3fq "$file" -o "$file.zst"
   zstd -dc "$file.zst"|cmp - "$file"
 done
)
while IFS=, read -r name turn w dcount l plies result fen;do
  line=$("${ATLAS:-target/release/atlas}" single "$base" "$fen")
  [[ "$line" == "$name unclocked=$result plies=$plies "* ]]
  printf '%s\t%s\t%s\t%s\n' "$name" "$turn" "$fen" "$line"
done <"$base.tmp" >"$base.tsv"
rm "$base"/*.i16
mv "$base.tmp" "$base.csv"
