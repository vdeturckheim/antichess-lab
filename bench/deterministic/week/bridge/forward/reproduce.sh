#!/usr/bin/env bash
# Restore one matched timing fixture and compare the two replay pipelines.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $4 =~ ^[0-3]$ ]] || { echo 'usage: reproduce.sh WEEK_BIN PILOT_BIN NEW_DIRECTORY RANK' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/../../recovery/strike/ten-g3/pilot/partition")
w=$(realpath "$1");z=$(realpath "$2");r=$4
mkdir "$3";cd "$3"
bash "$d/build.sh" built
bash "$d/stage.sh" built "$w" "$z" stage
bash "$d/negatives.sh" stage reject
case $r in
    0) bash "$p/h2/replay.sh" stage/white base
       input=base/joined/parent;order=ABBA;;
    1) mkdir base;input=base;order=BAAB
       zstd -qdc "$p/e4/2.zst" >base/1.dag
       sed -n '2p' "$p/e4/result.tsv" |cut -f1,2 >base/manifest;;
    2) mkdir base;input=base;order=BAAB
       zstd -qdc "$p/na3/win.zst" >base/1.dag
       cut -f1,2 "$p/na3/result.tsv" >base/manifest;;
    3) bash "$p/bb5/replay.sh" stage/week base
       input=base/full/parent;order=ABBA;;
esac
if ((r<2));then
    args=("$z/white/verify" "$z/white/verifybits" built/verifybits)
else
    args=("$w/verify-dag" "$w/verify-dag-bits" built/verify-dag-bits)
fi
bash "$d/compare.sh" "$order" "${args[@]}" "$input" paired
cmp "paired/sha256" "$d/rank$r/sha256"
cmp "paired/sign" "$d/rank$r/sign"
touch VERIFIED
