# Changing one rook move repairs a Black strategy

**Black wins after 9.f4 in both capture orders.** This covers 20 of 23 White ninth moves under the [chosen Black strategy](../../switch/). The remaining choices are 9.Nf3, 9.g3 and 9.h3. The earlier [56 unresolved histories](../) have fallen to [54](remaining), with 24 distinct full FENs. Both rule implementations checked the complete earlier position and the subproof after 12...Kxd6 on each history. This is a result inside the [2.d4 study](../../), with no conclusion about 2.d4, 1...Nc6 or 1.c4.

```text
1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Bxg5 a6
5.Qxd7 Kxd7 6.Bxe7 Nxe7 7.Kd2 Nd5 8.cxd5 Bd6
9.f4 Bxf4 10.Nf3 Bxh2 11.Nxh2 b6 12.d6 Kxd6
```

## Why the old strategy failed

The first proposal visited 104,342,458 positions. The [diagnostic](../../../../../strike/ten-g3/pilot/REPAIR.md) found 1,202 positions on paths to a quiet-clock risk. Twenty four-piece positions each admitted a 100-ply suffix. Our verifiers require a reset or terminal before such a line can be accepted. The [trace](risk.zst) describes the discarded proposal. A failed candidate establishes no result for the position.

Instead of trying to solve each four-piece position separately, we searched for a different choice higher up. The following continuation reaches the 22nd row of that trace.

```text
13.Ng4 Bxg4 14.Rxh7 Rxh7 15.Nc3 Bxe2 16.Kxe2 Rc8
17.b4 c5 18.bxc5 bxc5 19.Re1 a5 20.a4 Ke7
21.Rd1 Qxd1 22.Nxd1 c4 23.Nc3
```

The old pilot chose **23...Ra8**. We tested the legal moves at ten earlier decisions using the resident CUDA search. Of 171 histories in the initial batch, two answers at this position gave Black a verified win, **23...Re8** and **23...Kd7**. See the [batch log](rounds.tsv) and [position scores](screen.tsv). The chosen [GPU tree](gpu.zst) covers the position after 23...Re8. Including the rook move yields a [545-state strategy](patch.tsv) with 250 decisions and maximum length 16 plies. Reinserting it by exact position and replaying the resulting strategy removed 17,689,083 states, about 17% of the proposal.

## What the verifiers checked

The [result](result.tsv) gives the original history, side-to-move outcome, unfolded node count, distinct positions, Black decisions and maximum plies. The completed strategy has **86,653,375 positions, 53,356,077 decisions and depth 263**. Replaying it needs no tablebase, CUDA device or search results. Both checkers reconstruct legal responses and enforce their repetition and quiet-clock rules.

| Operation on one Linux GB10 | Elapsed seconds | Peak KiB |
|---|---:|---:|
| Rebuild after changing the rook move | 122.35 | 4,729,856 |
| Array replay | 112.73 | 17,035,264 |
| Bitboard replay | 505.31 | 23,839,168 |
| Encode move indices | 58.62 | 2,546,368 |
| Decode move indices | 44.53 | 2,558,720 |

[Timing rows](timing) record elapsed seconds, peak resident KiB and exit status. Codec timings measure the rank process in a pipeline. These are separate operations on a shared worker. They exclude finding the old proposal. The [archive](choices.zst) stores 27,920,111 bytes in place of 267,302,684 bytes of UCI moves. The decode reproduced the checked stream byte for byte.

## Reproduce the result

Use Linux with Bash, GNU tools, C++23, zstd and the week build dependencies. Reserve at least 32 GiB of free RAM and 1 GiB of temporary disk beyond the build.

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/joint/rook/re8
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/checked"
```

The script checks the GPU tree and replacement strategy, decodes the full certificate, checks its digest and runs the two complete replays. It tests the trace's structure separately. The invalid earlier proposal is deliberately excluded. The archive is enough to verify the result independently of that search.

## From 12...Kxd6 back to 9.f4

White may also play **5.Bxe7 Nxe7 6.Qxd7 Kxd7**. The board then matches the one in the first line. Both verifiers independently accepted the same 86,653,375-state strategy from the [second history](alternate.sign). That alone cannot close 9.f4, because the displayed continuation is only one way to reach 12...Kxd6.

The [parent template](parent.zst) provides a partial Black strategy from 9.f4 including the earlier branches. The twenty missing Black decisions occur one ply below the subproof's starting position. We inserted the child decisions, traversed the resulting graph again and obtained a [parent strategy](parent.sign) visiting 86,662,977 distinct positions with maximum length 270 plies. Each verifier checked all White replies on each prefix from move nine. The two parent runs and the alternate child ran on three separate GB10s. [Process timings](measured) give worker index, program, elapsed seconds, peak KiB and exit status. Workers 0 and 3 took the two parent histories in order and 1 took the second child.

To run those checks sequentially, first run the replay above. Use the [pilot build](../../../../../strike/ten-g3/pilot/) containing `splice`. The final audit accepts the earlier [rook replay](../) on the 56-history fork as input. It removes the two exact original histories only after both new parent signatures agree. The positional count keeps the player, en passant and both clocks. Ignoring clocks leaves 22 different boards.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$d/parents.sh" "$t/bin" "$t/pilot" "$t/checked/full/1.dag" "$t/parents"
# Set rook_cut to the 56-history result directory from ../replay.sh.
bash "$d/coverage.sh" "$t/bin" "$rook_cut" "$t/parents" "$t/coverage"
```
