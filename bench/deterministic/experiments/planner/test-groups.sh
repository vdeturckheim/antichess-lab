#!/usr/bin/env bash
# Standalone Linux regression test for the planner's layered selection.
set -euo pipefail
export LC_ALL=C
unset FISH
p=$(cd "$(dirname "$0")" && pwd)
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
mkdir bin source
touch source/{roots,base.tsv,hints.tsv,positions.tsv}
# Isolate grouping from move generation. The real frontier supplies the
# ordered six columns. The stub's one-argument form has no extra boards.
cat >bin/frontier <<'EOF'
#!/usr/bin/env bash
if (( $# == 3 ));then cat "$PLAN";fi
EOF
export PLAN=$w/plan
chmod +x bin/frontier
tr ' ' '\t' >plan <<'EOF'
xa2a4a7a5 x xa2a4 1 1 0
xb2b4a7a5 x xb2b4 0 1 0
xc2c4a7a5 x xc2c4 2 2 1
xc2c4b7b5 x xc2c4 2 2 1
xd2d4a2a1k x xd2d4 0 2 0
xd2d4a2a1q x xd2d4 0 2 0
EOF
printf '%s\n' xa2a4a7a5 xc2c4b7b5 xd2d4a2a1k >source/tried.txt
run() { LIMIT=$1 GAPS=$2 bash "$p/deepen.sh" "$w/bin" "$w/source" "$3"; }
# Exactly one place left. Neither pair can be split, and the wholly
# untried singleton must remain available for ordinary shallow search.
run 2 2 narrow
head -1 plan |cut -f1 |cmp - narrow/roots
tail -n +2 plan |cmp - narrow/remaining.tsv
# One attempted reply is enough to bring both siblings forward.
run 3 2 exact
sed -n '1p;3p;4p' plan |cut -f1 |cmp - exact/roots
sed -n '2p;5p;6p' plan |cmp - exact/remaining.tsv
run 5 2 full
sed '2d' plan |cut -f1 |cmp - full/roots
sed -n '2p' plan |cmp - full/remaining.tsv
run 5 1 capped
cmp capped/roots narrow/roots
cmp capped/remaining.tsv narrow/remaining.tsv
# Requeue intact skipped groups in the same order. No residual rows vanish.
tail -2 plan >left
PLAN=$w/left run 2 2 retry
cut -f1 left |cmp - retry/roots
test ! -s retry/remaining.tsv
: >source/tried.txt
if run 5 2 empty;then exit 1;else test "$?" == 3;fi
cmp plan empty/remaining.tsv
test ! -e empty/PREPARED
# Incomplete, duplicated and inconsistent parent lists must fail closed.
head -5 plan >incomplete
sed '6s/a2a1q/a2a1k/' plan >duplicate
sed '6s/2\t0$/3\t0/' plan >inconsistent
for name in incomplete duplicate inconsistent;do
    if PLAN=$w/$name run 5 2 "$name.out";then exit 1;else test "$?" == 2;fi
    test ! -e "$name.out/PREPARED"
    test ! -e "$name.out/roots"
done
echo PASS
