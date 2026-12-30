#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
mkdir "$2"
cd "$2"
cc=(g++ -O3 -std=c++23 -march=native -I"$repo" -I"$w/jobs" -I"$repo/bench/hard-search")
for v in verify verifybits; do "${cc[@]}" "$week/bridge/$v.cpp" -o "$v"; done
"${cc[@]}" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
p=xc2c4b7b5c4b5d7d6d1a4
s=b5a6d8b8b2b3b8b3a2b3e8d7b1a3d7c6a3b5c6b5a1b1b5a6c1a3a6a5a3d6e7d6b1d1a5b5
a=${p}b8a6a4a6c8a6$s
b=${p}c8a6a4a6b8a6$s
mkdir out
i=1
for m in g2g4 b3b4 d1a1 d1b1 d1c1 d2d4 e2e3 e2e4 f2f4 g1f3 g1h3 h2h3 h2h4; do
    printf '%s\t1\n' "$a$m" "$b$m" >>keys
    zstd -qdc "$d/codec/$m.zst" | ./ranks decode black "$a$m" >"out/$i.dag" 2>>sizes
    ln "out/$i.dag" "out/$((i+1)).dag"
    ((i+=2))
done
cmp keys "$d/keys"
cmp sizes "$d/sizes"
sha256sum -c "$d/sha256"
[[ $(head -1 out/1.dag) == g8e7 ]]
printf '%s\n' "$a" "$b" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >legal
{ cut -f1 keys; for k in "$a" "$b"; do printf '%s\n' "${k}d2d3" "${k}f2f3" "${k}g2g3"; done; } | sort | cmp - legal
./verify out <keys >array &
pid=$!
./verifybits out <keys >bits
wait "$pid"
cmp array bits
cmp array "$d/verify"
cut -f1,2 array | cmp - keys
echo 'Verified 13 Black strategies under both histories.'
