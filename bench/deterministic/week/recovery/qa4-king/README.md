# Black wins after 6.Kd1 in two move orders

The [compressed strategy](assembled/king.zst) covers **7,958,851 distinct states**, **4,939,025 Black decisions** and at most **226 further plies**. The mailbox and bitboard checkers accepted each [full history](assembled/roots) independently on two machines. Black plays **6...Bxe2**. Both 3.Qxc6 bxc6 4.cxd5 Qxd5 and 3.cxd5 Qxd5 4.Qxc6 bxc6 lead to the same strategy.

This brings [5...Bxg4](../qa4-c6/) to **14 of 19** White replies. The five still open are **6.a3, 6.a4, 6.Na3, 6.Nc3 and 6.b3**. Neither 2.Qa4 nor 1.c4 has been resolved here.

## Check the result without a GPU or tablebases

On Linux, use the [week build](../../) from the repository root. Install zstd and GNU time for the reconstruction. The first check reads the published strategy directly. The second command reconstructs it from 275 trees and [five endgame strategies](endings/), then replays the reconstructed result.

```bash
week=bench/deterministic/week
d=$week/recovery/qa4-king
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/assembled/check.sh" "$t/bin" "$t/quick"
cmp "$t/quick/verify-dag.tsv" "$d/assembled/verify-dag.tsv"
bash "$d/assemble.sh" "$t/bin" "$t/full"
cmp "$t/quick/1.dag" "$t/full/final/1.dag"
```

The merge must emit one [available root with zero holes](assembled/table). Each checker then verifies the same move stream under both histories, including the preceding moves, clocks and repetition constraints. [Replay output](assembled/verify-dag.tsv) lists history, result for the side to move, unfolded nodes, distinct states, Black choices and maximum additional plies. The unfolded count exceeds 64 bits. It counts shared states many times.

| Stage on one shared Linux GB10 | Seconds | Peak KiB |
|---|---:|---:|
| [Merge and select](assembled/merge.time) | 44.17 | 2,115,712 |
| [Mailbox replay, both histories](assembled/verify-dag.time) | 19.89 | 1,591,808 |
| [Bitboard replay, both histories](assembled/verify-dag-bits.time) | 79.37 | 2,208,704 |

These measurements exclude discovery, staging the inputs, initial tree checks, compression and the second machine. No opening-level speedup or time estimate follows.

## First experiment, switching Black's tenth move

After **1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4 Bxg4 6.Kd1**, the [earlier plan](../qa4-c6/) left **11.Rxc6** open. Instead of 10...Kd7, try **10...f5**.

```text
6...Bxe2 7.Nxe2 Qxa2 8.Rxa2 Rc8 9.Rxa7 Ra8 10.Rxc7 f5
├── 11.Rxc6                     Black wins (17 nodes)
└── 11.Rxe7 Kxe7
    ├── 19 White moves          Black wins, including 12.Ng1 (132,964 nodes)
    └── 12.Na3 Rxa3 13.bxa3 c5
        ├── 17 White moves      Black wins
        └── 14.Nd4 cxd4
            ├── 17 White moves  Black wins, including 15.Kc2 (39,549 nodes)
            └── 15.Bg2          Open
```

The [remaining position](gap) has Black to move.

```text
5bnr/4k1pp/8/5p2/3p4/P7/3P1PBP/2BK3R b - - 1 15
```

There are 54 new proof trees with 175,785 total node visits, plus three earlier wins that cover 7.Kxe2, 7.Bxe2 and 10.Rxa8. The 10...f5 strategy depends on the result at 15.Bg2. At this stage 15.Bg2 was the only gap in the new plan.

## Replay the intermediate results

From the repository root, with zstd installed, run

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/qa4-king/replay.sh" "$t/bin"
```

The script replays each proof with both native checkers and reconstructs the plan in a fresh private book with search disabled. It requires the exact unresolved history. The 54 new rows are ordered as in [signs.tsv](signs.tsv), each with the side-to-move result and replay node count.

## Search

CUDA scout first screened alternatives at and before 10.Rxc7, then expanded all replies to selected Black moves. The contributing probes used negamax128 with 5,600,000 slots for 11.Rxc6, counter128 with 1,120,000 for the twelfth moves, bands128 with 2,280,000 for the fourteenth moves and material128 with 3,360,000 for the fifteenth. The two large trees came from CPU split search, with profile 14 and scale 6. To repeat these two searches with the same week binaries, run

```bash
d=$week/recovery/qa4-king
for n in 132964 39549; do
  key=$(awk -v n="$n" '$3==n{print $1}' "$d/signs.tsv")
  "$t/bin/jobs/split" "$key" black 87600000 14 6 3 "$t/$n.gaps" >"$t/$n.tsv"
  test ! -s "$t/$n.gaps"
  "$t/bin/check" <"$t/$n.tsv" >"$t/$n.sign"
  "$t/bin/bits" <"$t/$n.tsv" | cmp - "$t/$n.sign"
  cat "$t/$n.sign"
done
```

## A further split after 15...f4

The second pass of the replay script adds [218 Black wins](f4.tsv) with 60,501 node visits to the same book. It rebuilds from 6.Kd1 and checks that the [five unanswered histories](f4.open) are exactly the following lines after 15...f4.

| White 16 | Black 16 | White 17 | Black 17 | White 18 |
| --- | --- | --- | --- | --- |
| Kc2 | Nf6 | Bd5 | Nxd5 | Kb2 |
| Ke2 | Nf6 | Bd5 | Nxd5 | Ke3 |
| Be4 | h5 | Bxh7 | Rxh7 | Kc2 |
| Bf3 | g5 | Bd5 | Bg7 | Bxg8 |
| Bf3 | g5 | Be4 | h5 | Bxh7 |

The main search used CPU split with 62,100,000 slots, profile 14, scale 6 after those four sixteenth moves. Selected eighteenth moves were evaluated by CUDA scout with negamax128 and 6,730,000 slots or deeper CPU probes. In particular, 16.Bf3 g5 17.h4 gxh4 18.Rxh4 was resolved for Black through 18...h6 19.Rxh6 Bxh6, with 31,015 nodes in the assembled tree. The two White replies on move 19 include 19.Rxf4. These counts describe this one choice of continuation. The [endgame experiment](endings/) subsequently closed all five gaps.
