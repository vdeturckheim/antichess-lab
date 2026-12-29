#!/usr/bin/env bash
# Self-contained Linux checks. No engine download or live journal required.
set -euo pipefail
export LC_ALL=C PASSES=1
unset BOOK HINTS FISH PREVIOUS
d=$(cd "$(dirname "$0")" && pwd)
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
b=$w/bin
bash "$d/build.sh" "$b"
cd "$w"
r="$d/results"
"$b/check" --positions <"$d/openings.txt" >first
[[ $(wc -l <first) == 20 ]]
cut -f1,2 "$r/first-hints.tsv" | cmp - first
gzip -dc "$r/first.tsv.gz" >book
"$b/check" <book >known
awk '$2!= "unknown"' "$r/guided.tsv" | cmp - known
HINTS="$r/first-hints.tsv" bash "$d/solve.sh" "$b" "$d/openings.txt" a 2000000 3
cmp a/proofs.tsv book
cmp a/status.tsv "$r/guided.tsv"
HINTS="$r/first-hints.tsv" bash "$d/solve.sh" "$b" "$d/openings.txt" b 2000000 1
cmp a/proofs.tsv b/proofs.tsv
cmp a/status.tsv b/status.tsv
cut -f1 known >easy
FISH=/nonexistent BOOK=book bash "$d/solve.sh" "$b" easy c 1 1
cmp c/proofs.tsv book
test ! -s c/queue
# Three root strategies should still be reconstructible with small leaf budgets.
HINTS="$r/first-hints.tsv" bash "$d/round.sh" "$b" "$d/openings.txt" e 16 1000000 2
cmp e/status.tsv a/status.tsv
cmp e/proofs.tsv book
PREVIOUS=e bash "$d/round.sh" "$b" "$d/openings.txt" f 2 1 1
cmp f/status.tsv a/status.tsv
test "$(sort -u f/tried.txt | wc -l)" == 18
test "$(wc -l <f/tasks.txt)" == 2
# Require a complete batch, and never silently replace outputs or trust hints.
if bash "$d/solve.sh" "$b" easy c 1 1 2>/dev/null; then exit 1;fi
printf 'xc2c4\n' >root
"$b/check" --positions <root | awk '{print $0"\ta2a4"}' >illegal
for script in solve round;do
    if HINTS=illegal bash "$d/$script.sh" "$b" root "bad-$script" 1 1 2>/dev/null; then exit 1;fi
    test ! -e "bad-$script/COMPLETE"
done
if HINTS="$r/first-hints.tsv" bash "$d/solve.sh" "$b" root stale 1 1 >/dev/null 2>&1; then exit 1;fi
if BOOK=illegal bash "$d/solve.sh" "$b" root fake 1 1 2>/dev/null; then exit 1;fi
bash "$d/solve.sh" "$b" root tiny 1 1
test -f tiny/verified.tsv && test ! -s tiny/verified.tsv || exit 1
printf 'xc2c4\tunknown\t0\n' | cmp - tiny/status.tsv
"$b/frontier" "$d/d6-open.txt" >snapshot
[[ $(wc -l <snapshot) == 21380 ]]
# Different weights can prove the same position. Verify each input first.
for host in A B C D;do
    gzip -dc "$r/cut/$host.tsv.gz" >"$host.raw"
    "$b/check" <"$host.raw" |cmp - "$r/cut/$host.tsv"
done
gzip -dc "$d/reuse/additional.tsv.gz" >additional
"$b/check" <additional >additional.signs
awk -F'\t' '!seen[$1]++' A.raw B.raw C.raw D.raw additional >all
"$b/check" <all >verified
awk '{n+=$3}END{if(NR!=75||n!=517480)exit 1}' verified
awk 'length($1)==33&&$2==-1{print substr($1,1,29)}' verified |sort -u >parents
"$b/combine" parents all >raised
"$b/check" <raised |awk '$2!=1{bad=1}{n+=$3}END{if(bad||NR!=56||n!=427361)exit 1}'
echo PASS
