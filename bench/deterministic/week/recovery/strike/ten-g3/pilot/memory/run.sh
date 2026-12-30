#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
unset PILOT_DEFER_MISSING PILOT_RESET_DEPTH PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_MERGE
[[ $# == 2 ]] || { echo 'usage: run.sh PILOT_BUILD NEW_DIRECTORY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/../pin.sh" "$d/files.sha256" tables
export WDL=$PWD/tables
zstd -qdc "$d/plan.zst" >plan
k=$(cut -f1 "$d/manifest")
head -1 "$d/measures.tsv" >measured
i=0
for f in finish finish-small finish-small finish;do
    i=$((i+1))
    /usr/bin/time -o "$i.time" -f '%e\t%M' "$bin/$f" "$k" plan 22000000 "$i" >"$i.out"
    paste "$i.out" "$i.time"|awk -v i="$i" -v f="$f" '{print i"\t"f"\t"$0}' >>measured
    sha256sum "$i/1.dag"|cut -d' ' -f1 |cmp - "$d/sha256"
    cmp 1/1.dag "$i/1.dag"
done
for v in verify verifybits;do
    "$bin/white/$v" 1 <"$d/manifest"|cmp - "$d/verify.tsv"
done
cmp <(cut -f1-6 measured) <(cut -f1-6 "$d/measures.tsv")
cat measured
