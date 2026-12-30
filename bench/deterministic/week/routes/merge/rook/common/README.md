# One position could settle both rook moves

A **White win** on the board below would give White **two** winning continuations after 11...Qxb1 in the [rook study](../). Both lines remain open. The rest of the 3.Qc2 strategy and the opening would still require separate proofs.

```text
1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7 5.f3 Rxh2
6.Rxh2 Bxf3 7.exf3 Nc6 8.bxc6 Qc8 9.Ba6 Qxa6
10.Rh8 Qxa2 11.Rxg8 Qxb1

A   12.Rxa7 Rxa7 13.Rxf8 Qxb2 14.Bxb2 Kxf8 15.Bxg7 Kxg7
F   12.Rxf8 Qxb2 13.Bxb2 Kxf8 14.Rxa7 Rxa7 15.Bxg7 Kxg7

    White to play on move 16
8   . . . . . . . .
7   r . p . p p k .
6   . . P p . . . .
5   . . . . . . . .
4   . . . . . . . .
3   . . . . . P . .
2   . . . P . . P .
1   . . . . K . N .
    a b c d e f g h
```

The [previous archive](../) covers all Black alternatives at move 12. From the two [remaining histories](initial), both legal move generators agree that route F needs no other Black replies. Route A has two deviations on move 13.

* **13...Kxf8** loses in a 43-node tree.
* **13...Qxc1** loses to **14.Rxf7**. Two independent checkers replayed 4,893,094 states beginning with White's rook capture. The [compressed proof](rx.zst) starts immediately after the capture. The checker prepends 14.Rxf7 and repeats both verifications.

The two final boards have identical piece placement, side to move, en passant state and clock. We would still require independent replay from both histories for any future certificate.

## Results of the next search

All **11** White moves remain unresolved. Each permits 20 Black replies. Of those 220 positions, we verified 61 White wins. [16.g4](counts) has the greatest coverage with nine. High local coverage alone is a [poor basis for predicting a win](../../../../alternatives/control/). An additional 490 independently checked results one ply lower supplied no further complete parents.

## Reproducing the checks

Use the Linux tools and variables from the [parent replay instructions](../). Run the parent check as well to verify every alternative to move 12.

```bash
bash "$d/common/replay.sh" "$t/pilot/white" "$t/week" "$t/common"
```

The script checks the two paths, the 208 original GPU trees, the compressed CPU certificate, and the 551 subsequent GPU trees. It verifies the counts against freshly generated legal moves and repeats the composition that found no additional parents. See [output](replay.log) and [wall seconds, user seconds, peak KiB and exit status](replay.time).

For discovery, the four CUDA workers received disjoint sets of histories in the order produced by [successors.cpp](../../../../b6/reorder/successors.cpp). We used the same [counter128 configuration](../../knight/screen.sh) throughout. In the replay directory use the local service and the inputs already generated for each zero-based rank.

```bash
export SCOUT_GROUP=0 SCOUT_PARENTS=0 SCOUT_POLICY=counter128 RESIDENT_SLOTS=480000000
w=$t/week
cd "$t/common"
"$w/scout" "$owner" "$w/check" "$w/bits" initial-gpu 19800000 <"rank$rank"
for file in second third;do
    cap=9400000
    if [[ $file == third ]];then cap=2750000;fi
    awk -v r="$rank" '(NR-1)%4==r' "$file" |"$w/scout" "$owner" "$w/check" "$w/bits" "gpu-$file" "$cap"
done
```

Each rank's numbered TSV file reports the first screen. The files ending in `.second.tsv` report both later screens. The corresponding `.zst` archives contain the accepted trees. CPU probes on all 11 moves used the four-piece pilot at profile 13, scale 4 and pruning level 6 with 28.5 million slots per move. Each `.cpu` row contains the move followed by the pilot's seven counters. None supplied a complete strategy.

For 14.Rxf7 the White pilot used the same settings and 46.2 million slots. The [first pass](rx.times) left 584 deferred decisions at reset depth 14. Reusing that stream at depth 28 left three. Depth 54 finished the proof. We used the [same completion budgets and measurement format](../) as on the earlier 13.Rxa7 proof.
