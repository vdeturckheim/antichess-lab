#!/usr/bin/env bash
# Run on the validated streams created by replay.sh.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: compare76.sh WHITE_BIN REPLAY_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
base=$(realpath "$2")
mkdir -- "$3"
cd "$3"
mkdir dag
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN
awk 'NR==FNR{n[$1]=NR;next} !($1 in n){exit 1} {print n[$1]}' "$base/manifest" "$d/run76/manifest" >indexes
i=0
while read -r j;do
    ((++i))
    ln -s "$base/dag/$j.dag" "dag/$i.dag"
done <indexes
[[ $i == 76 ]]
root=$(head -1 "$base/manifest"|cut -c1-57)
m=$d/run76/manifest
code=0
/usr/bin/time -f '%e %U %M %x' -o join.time "$v/join" "$root" /dev/null /dev/null old "$m" dag >holes ||code=$?
[[ $code == 2 ]]
cmp holes "$d/run76/holes"
code=0
/usr/bin/time -f '%e %U %M %x' -o stitch.time "$base/stitch" white "$root" "$m" dag >partial 2>unresolved ||code=$?
[[ $code == 2 ]]
cmp unresolved "$d/run76/unresolved"
awk '$1=="missing"{print $2}' unresolved|cmp - <(cut -f1 holes)
cat join.time stitch.time
