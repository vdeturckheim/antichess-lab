#!/usr/bin/env bash
# Precondition: verified archives for all five promotion types.
set -euo pipefail
p=$1
[[ $p =~ ^[NBRQK]$ ]]
d=build/pawn
mkdir -p "$d" build/five
exec 9>build/five/worker.lock
flock 9
[[ ! -s $d/$p.csv ]] || exit 0
test "$(df -Pk .|awk 'END{print $4}')" -gt 45000000
test "$(awk '/MemAvailable:/{print $2}' /proc/meminfo)" -gt 30000000
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-12}
tmp=$(mktemp -d "$d/stage.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
for t in N B R Q K;do
  for file in build/seven/data/"$p$t"/*.i16.zst;do
    zstd -dq "$file" -o "$tmp/$(basename "$file" .zst)"
  done
  (cd "$tmp";sha256sum --check --status "../../seven/data/$p$t.sha256")
done
"$d/pawn" "$p" 6 "$tmp" >"$d/$p.tmp" 2>"$d/$p.log"
test "$(grep -Ec ',[wb],' "$d/$p.tmp")" -eq 12
mkdir -p "$d/$p"
(
 cd "$tmp"
 sha256sum *vP.i16 >"../$p.sha256"
 for file in *vP.i16;do
   zstd -T3 -3fq "$file" -o "../$p/$file.zst"
   zstd -dc "../$p/$file.zst"|cmp - "$file"
 done
)
mv "$d/$p.tmp" "$d/$p.csv"
