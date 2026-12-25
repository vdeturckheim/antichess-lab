#!/usr/bin/env bash
# Generate a single layer with compact promotion slices. n=6 reproduces
# the previous seven-man calculation. n=7 builds the eight-man table.
set -euo pipefail
p=$1 n=$2
[[ $p =~ ^[NBRQK]$ && $n =~ ^[67]$ ]]
base=build/pawn
d=$base/large
mkdir -p "$d" build/five
exec 9>build/five/worker.lock
flock 9
t=$d/$p$n
[[ ! -s $t.csv ]] || exit 0
test "$(df -Pk .|awk 'END{print $4}')" -gt 111000000
test "$(awk '/MemAvailable:/{print $2}' /proc/meminfo)" -gt 97500000
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-16}
tmp=$(mktemp -d "$d/stage.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
for k in $((n-1)) "$n";do
  prefix=$(printf "%${k}s" "" |tr ' ' "$p")v
  setdir=data
  if ((k==7));then setdir=large;fi
  if ((k<n));then
    zstd -dq "$base/$p/${prefix}P.i16.zst" -o "$tmp/${prefix}P.i16"
    grep -F "  ${prefix}P.i16" "$base/$p.sha256" | (cd "$tmp";sha256sum --check --status -)
  fi
  for type in N B R Q K;do
    a=build/seven/$setdir/$p$type
    name=$prefix$type
    mkfifo "$tmp/input"
    sha256sum <"$tmp/input" >"$tmp/digest" &
    pid=$!
    zstd -dc "$a/$name.i16.zst" |tee "$tmp/input"| "$base/slice" "$k" >"$tmp/$name.i8"
    wait "$pid"
    rm "$tmp/input"
    grep -Fxq "$(cut -d' ' -f1 "$tmp/digest")  $name.i16" "$a.sha256"
  done
done
"$base/packed" "$p" "$n" "$tmp" >"$t.tmp" 2>"$t.log"
out=${prefix}P.i16
(cd "$tmp"; sha256sum "$out") >"$t.sha256"
if ((n==6));then
  grep -Fxf "$t.sha256" "$base/$p.sha256" >/dev/null
  grep "^${prefix}P," "$base/$p.csv"|cmp - "$t.tmp"
else
  zstd -T6 -3fq "$tmp/$out" -o "$d/$out.zst"
  zstd -dc "$d/$out.zst"|cmp - "$tmp/$out"
fi
mv "$t.tmp" "$t.csv"
