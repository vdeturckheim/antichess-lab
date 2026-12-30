#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
h=$(realpath "$d/../../..")
w=$(realpath "$h/../../../../../..")
repo=$(realpath "$w/../../..")
white=$(realpath "$1")
mkdir -- "$2"
cd "$2"
mkdir final
g++ -std=c++23 -O3 -march=native -I"$repo" "$w/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(cat "$h/root")g3g4h5g4h2h3g4h3h1h3f7g6
zstd -qdc "$d/win.zst" |./ranks decode white "$k" >final/1.dag 2>stats
cmp stats "$d/stats"
alt=${k/b7b5c4b5c8a6b5a6c7c5d2c3/c7c5d2c3b7b5c4b5c8a6b5a6}
for key in "$k" "$alt";do
    printf '%s\t1\n' "$key" "${key/g5e3f2e3/g5g3f2g3}"
done >request
[[ $(sort -u request|wc -l) == 4 ]]
for i in 2 3 4;do ln final/1.dag "final/$i.dag";done
for v in verify verifybits;do "$white/$v" final <request >"$v";done
cmp verify verifybits
cmp request <(cut -f1,2 verify)
head -1 verify >final/sign
cmp final/sign "$d/sign"
[[ $(cut -f2- verify|sort -u|wc -l) == 1 ]]
cat verify
