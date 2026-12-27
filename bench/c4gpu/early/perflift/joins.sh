#!/usr/bin/env bash
# Run only in test.sh's empty temporary directory containing ref, fast and replay.
set -euo pipefail
mkdir more
cd more
mkdir trees
terminal='{"outcome":"win","children":[]}'
# Two rooks protect one another. Both captures win in three nodes.
# The first equal-cost move in legal() order must be retained.
printf 'x\t8/8/8/8/8/1rr5/1K6/8 w - - 0 1\n' >seed
cp seed all.tsv
printf 'xb2b3\t8/8/8/8/8/1Kr5/8/8 b - - 0 1\n' >>all.tsv
printf 'xb2c3\t8/8/8/8/8/1rK5/8/8 b - - 0 1\n' >>all.tsv
printf 'xb2b3c3b3\t8/8/8/8/8/1r6/8/8 w - - 0 2\n' >>all.tsv
printf 'xb2c3b3c3\t8/8/8/8/8/2r5/8/8 w - - 0 2\n' >>all.tsv
printf 'xb2b3c3b3\t%s\nxb2c3b3c3\t%s\n' "$terminal" "$terminal" >trees/certificates.tsv
for bin in ref fast;do
    ../"$bin" trees joined seed <all.tsv
    ../replay "$(cut -f2 seed)" joined/x.json | grep -Fx win,3
    grep -Fq '"move":"b2c3"' joined/x.json
    mv joined "$bin.win"
done
diff -qr --exclude=lift.memo ref.win fast.win
# Two non-royal kings can each take the last enemy rook. A loss certificate
# must account for both captures. With only one proof the parent stays open.
printf 'x\t8/8/8/8/8/1r6/1KK5/8 w - - 0 1\n' >seed
cp seed all.tsv
printf 'xb2b3\t8/8/8/8/8/1K6/2K5/8 b - - 0 1\n' >>all.tsv
printf 'xc2b3\t8/8/8/8/8/1K6/1K6/8 b - - 0 1\n' >>all.tsv
for bin in ref fast;do
    printf 'xb2b3\t%s\n' "$terminal" >trees/certificates.tsv
    ../"$bin" trees joined seed <all.tsv
    test ! -e joined/x.json
    grep -q $'^x\t0\t1\t2\t' joined/status.tsv
    printf 'xc2b3\t%s\n' "$terminal" >>trees/certificates.tsv
    ../"$bin" trees joined seed <all.tsv
    ../replay "$(cut -f2 seed)" joined/x.json | grep -Fx loss,3
    mv joined "$bin.loss"
done
diff -qr --exclude=lift.memo ref.loss fast.loss
# The first variation revisits the initial board. Reject immediately, before
# a false terminal leaf or any missing siblings can affect the result.
printf 'x\t7k/8/8/8/8/8/8/K7 w - - 0 1\n' >seed
proof=$terminal
for entry in loss:g8h8 win:b1a1 loss:h8g8 win:a1b1;do
    printf -v proof '{"outcome":"%s","children":[{"move":"%s","proof":%s}]}' "${entry%:*}" "${entry#*:}" "$proof"
done
printf 'x\t%s\n' "$proof" >trees/certificates.tsv
for bin in ref fast;do
    if ../"$bin" trees "$bin.cycle" seed <seed 2>log;then exit 1;fi
    grep -Fq repetition log
done
echo 'Join choices, missing siblings and repetition checks passed.'
