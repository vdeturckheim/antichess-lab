#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
mkdir -p build
for name in check-dag join-dag;do
  c++ -O3 -std=c++23 "$s/$name.cpp" -o "build/$name"
done
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
f=$work/test.dag
reject() {
  if build/check-dag "$1" "$f" >"$work/out" 2>"$work/err";then
    echo "Unexpectedly accepted $1" >&2;exit 1
  fi
  grep -q "$2" "$work/err"
}
ep='8/8/8/8/3pP3/8/5P2/8 b - e3 0 1'
echo d4e3 >"$f"
build/check-dag "$ep" "$f"|grep '^win,3,3,1,2,1$'
reject "${ep/e3 0/- 0}" 'illegal Black move'
reject "${ep/ 0 1/ 99 1}" 'root clock'
echo d4d3 >"$f"
reject "$ep" 'illegal Black move'
promo='8/8/8/8/8/8/p1N5/8 b - - 0 1'
for p in n b r q k;do
  echo a2a1$p >"$f"
  build/check-dag "$promo" "$f"|grep '^win,3,3,1,2,1$'
done
echo "$f" |build/join-dag "$promo" >"$work/merged.dag"
cmp "$work/merged.dag" "$f"
echo a2a1k >>"$f"
reject "$promo" 'trailing'
: >"$f"
reject "$promo" 'missing Black move'
reject '8/8/8/8/8/8/8/7r w - - 0 1' 'White terminal'
printf 'h8h7\nh7h8\n' >"$f"
reject '7r/8/8/8/8/8/8/K7 b - - 0 1' cycle
