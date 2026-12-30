#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$1"
cd "$1"
mkdir -p "first dir" second
# Fixtures exercise filename and length checks only. No table is probed.
truncate -s 80 "first dir/NvK.stbw" second/NvK.stbw second/BPvN.gtbz
truncate -s 81 second/QvR.stbw
printf 'MISSING\tNvK.stbw\nMISSING\tNvK.stbw\nMISSING\tBPvN.gtbz\nMISSING\tQvR.stbw\nMISSING\t../../x\n' >log
bash "$d/pool.sh" result "first dir" second <log
printf 'BPvN.gtbz\nNvK.stbw\n' |cmp - result/found
echo QvR.stbw |cmp - result/missing
[[ $(readlink result/tables/NvK.stbw) == "$PWD/first dir/NvK.stbw" ]]
(cd result/tables && sha256sum -c ../checksums)
if bash "$d/pool.sh" result second <log 2>/dev/null;then exit 1;fi
bash "$d/pool.sh" empty second </dev/null
[[ ! -s empty/checksums && ! -s empty/found ]]
