#!/usr/bin/env bash
# Run one dispatcher per machine from the same local filesystem.
# Usage: dispatch.sh host label graph|five threads [cpu-list] [mirror]
set -euo pipefail
host=$1 label=$2 mode=$3 workers=$4 cores=${5:-} mirror=${6:-0}
dir=build/census
mkdir -p "$dir"/{claims,done,"$label",tables}
opts=(-o ProxyCommand=none -o BatchMode=yes -o ConnectTimeout=12 -o ServerAliveInterval=20)
while read -r c;do
  [[ "$c" =~ ^[NBRQK]+v[NBRQK]+$ ]] || exit 1
  [[ -f "$dir/done/$c" ]] && continue
  mkdir "$dir/claims/$c" 2>/dev/null || continue
  echo "$label" >"$dir/claims/$c/owner"
  [[ -f "$dir/done/$c" ]] && continue
  set -x
  ssh -n "${opts[@]}" "$host" "cd antichess-lab && ${cores:+taskset -c $cores }bash bench/five/one.sh $c $mode $workers"
  rsync -a -e 'ssh -o ProxyCommand=none' "$host:antichess-lab/build/census/$c.csv" "$host:antichess-lab/build/census/$c.log" "$host:antichess-lab/build/census/$c.sha256" "$dir/$label/"
  if [[ "$mirror" == 1 ]]; then
    rsync -a -e 'ssh -o ProxyCommand=none' "$host:antichess-lab/build/census/$c.i16.zst" "$dir/tables/"
    actual=$(zstd -dc "$dir/tables/$c.i16.zst"|shasum -a256|cut -d' ' -f1)
    test "$actual" = "$(cut -d' ' -f1 "$dir/$label/$c.sha256")"
    ssh -n "${opts[@]}" "$host" "rm antichess-lab/build/census/$c.i16.zst"
  fi
  echo "$label" >"$dir/done/$c"
  set +x
done <bench/five/classes.txt
