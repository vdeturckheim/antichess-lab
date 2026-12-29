#!/usr/bin/env bash
# Read an inactive campaign checkpoint and a read-only snapshot of latest.tsv.
# All verification runs before the new worker is allowed to start.
set -euo pipefail
umask 077
export LC_ALL=C
bin=$(realpath "$1")
lane=$(realpath "$2")
old=$(realpath "$3")
out=$4
mkdir -- "$out"
cd "$out"
touch MIGRATING
exec 7<"$old/lock"
flock -n 7
n=0
for candidate in "$old"/round.*;do
    i=${candidate##*.}
    if [[ $i =~ ^[1-9][0-9]*$ && -f $candidate/SUBMITTED && -f $candidate/COMPLETE ]] && ((i>n));then
        n=$i
    fi
done
prev=$old/round.$n
[[ $n != 0 && -s $prev/positions.tsv ]]
cp "$old/roots" "$old/hints.tsv" "$prev/positions.tsv" "$prev/tried.txt" .
for i in {1..12};do
    stat0=$(stat -c '%i %s %y' "$lane/latest.tsv")
    cp --reflink=auto "$lane/latest.tsv" snapshot.tmp
    if [[ -s snapshot.tmp && $stat0 == "$(stat -c '%i %s %y' "$lane/latest.tsv")" ]] &&
        [[ $(tail -c1 snapshot.tmp|wc -l) == 1 ]];then
        mv snapshot.tmp snapshot
        break
    fi
    sleep 1
done
"$bin/harvest" "$lane" snapshot positions.tsv >local.tsv
cat "$prev/evidence.tsv" "$prev/composed.tsv" local.tsv | "$bin/graft" - positions.tsv >base.tsv
"$bin/check" <base.tsv >signs
"$lane/audit" <base.tsv >audit
cmp signs audit
echo "from $n checked $(wc -l <signs)"
touch PREPARED
