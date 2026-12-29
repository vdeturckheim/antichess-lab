#!/usr/bin/env bash
# Union frozen checkpoints, retain exact histories, and replay strategies
# from every imported subtree against all the other decision points.
set -euo pipefail
export LC_ALL=C
umask 077
b=$(realpath "$1")
s=$(realpath "$2")
out=$(realpath -m "$3")
shift 3
test -e "$s/COMPLETE"
mkdir -- "$out"
touch "$out/MIGRATING"
for src in "$@";do
    test -e "$src/PREPARED"
    cat "$src/roots" >>"$out/keys"
    cat "$src/tried.txt" >>"$out/tried"
    cat "$src/positions.tsv" >>"$out/targets"
    cat "$src/base.tsv" >>"$out/orig"
done
cd "$out"
sort -u targets >positions.tsv
sort -u keys >roots
sort -u tried >tried.txt
cat "$s/proofs" >>orig
"$b/graft" orig positions.tsv >base.tsv
touch hints.tsv followup
cut -f1 orig |sort -u >old
cut -f1 base.tsv |sort >new
comm -13 old new >added
comm -23 old new >missing
test ! -s missing
wc -l roots positions.tsv tried.txt old new added
touch PREPARED
