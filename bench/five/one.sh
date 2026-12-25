#!/usr/bin/env bash
# Generate one table and publish its checkpoint last.
set -euo pipefail
mkdir -p build/five
exec 9>build/five/worker.lock
flock 9
class=$1 mode=$2 threads=$3
[[ "$class" =~ ^[NBRQK]{3,4}v[NBRQK]{1,2}$ && ${#class} -eq 6 && "$mode" =~ ^(graph|five)$ ]]
d=build/census
mkdir -p "$d"
base="$d/$class"
if ! [[ -s "$base.csv" ]];then
  test "$(df -Pk .|awk 'END{print $4}')" -gt 5242880
  test "$(awk '/MemAvailable:/{print $2}' /proc/meminfo)" -gt 15728640
  export OMP_NUM_THREADS=$threads
  if [[ -f build/five/use-mask ]];then
    export FIVE_MASK=1
    mode=bitmap
  fi
  echo "$mode $threads" >"$base.log"
  build/five/"$mode" "$class" "$base.i16" >"$base.tmp" 2>>"$base.log"
  [[ "$(wc -l <"$base.tmp")" == 2 ]]
  (cd "$d";sha256sum "$class.i16" >"$class.sha256")
  zstd -f -T2 -3q "$base.i16" -o "$base.i16.zst"
  zstd -tq "$base.i16.zst"
  rm "$base.i16"
  mv "$base.tmp" "$base.csv"
fi
cat "$base.csv"
