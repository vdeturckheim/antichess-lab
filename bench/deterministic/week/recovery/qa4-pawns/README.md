# Three pawn moves after 5...Bxg4

The [5.g4 position](../qa4-c6/) arises after **1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5**. Against 5...Bxg4 the three pawn moves studied here remain open. One common reply can now be eliminated for all three.

**After 6.a3, 6.a4 or 6.b3, 6...Qxh1 loses to 7.e4.** The independent checkers accepted White trees of 1,930, 1,644 and 9,950 nodes respectively. In the b3 line a direct search from 6...Qxh1 selected 7.Kd1 and stalled. Testing 7.e4 separately proved the win after 287,400 expansions.

## Priority for Black

Among three frozen strategies **6.b3** had the fewest open histories. These are scheduling snapshots from different searches. A lower count can still entail more work. The files include only the open keys.

| Sixth move | Selected Black reply | Unresolved histories |
| --- | --- | ---: |
| 6.a3 | Bxe2 | [965](a2a3.gaps.zst) |
| 6.a4 | Qxd2 | [2,830](a2a4.gaps.zst) |
| 6.b3 | Bxe2 | [309](b2b3.gaps.zst) |

For the b3 strategy, 238 were under 7.Kxe2, 58 under 7.Bxe2 and 13 under 7.Nxe2. Start with **7.Nxe2**. Here are the moves of the partial Black strategy that lead to its remaining obligations.

```text
6.b3 Bxe2 7.Nxe2 Qxb3 8.axb3 Rc8 9.Rxa7 Ra8 10.Rxc7 f5
11.Rxe7 Nxe7 12.d3 Ra4 13.bxa4 g5 14.Bxg5 Rg8 15.Bxe7 Kxe7
```

* **16.Ng3 Rxg3 17.fxg3 f4 18.gxf4** leaves one open history.
* **16.Rg1 Rxg1 17.Nxg1 f4** leaves twelve.

The [13 open histories](remaining) and 45 checked sibling trees reconstruct this partial strategy. Neither side obtained a complete proof on these histories in the bounded probes. Two attractive alternatives lose for Black. After **15...Bxe7**, White wins with **16.Na3**. After **15...Kxe7 16.Rg1 Rxg1 17.Nxg1 Bh6**, White wins with **18.f4**.

## Reusing the work

The same 45 sibling trees and 13 gaps work after **6.b3 Qxb3 7.axb3 Bxe2 8.Nxe2**. Each capture order also works after **3.cxd5 Qxd5 4.Qxc6 bxc6**. All four histories pass independent replay from the initial position.

A separate 40,346-node Black win after **6.a3 Bxe2 7.Bxe2 Qxd2 8.Nxd2** also passes both checks after **6.a3 Qxd2 7.Nxd2 Bxe2 8.Bxe2** and both third-move orders. The combined [194 records](signs.tsv) include the repeated histories. A position database indexed 51 different boards among them.

## Reproduction

From the repository root on Linux with zstd, replay the trees and confirm the exact remaining histories. The second script reruns the five canonical White refutations and checks byte equality. The other trees are frozen witnesses from earlier runs.

```bash
week=bench/deterministic/week
d=$week/recovery/qa4-pawns
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
bash "$d/regenerate.sh" "$t/bin"
```

The paired jobs and CSV files follow the [native split format](../qa4-c6/). The initial sweep is in [screen.csv](screen.csv). The a4 follow-ups are in [first.csv](first.csv) and [A4.csv](A4.csv). [probes.csv](probes.csv) and [contra.csv](contra.csv) test opposite sides of the 13 remaining b3 boards, [trace.csv](trace.csv) tests alternatives on move 17 and [refs.csv](refs.csv) records the White refutations and the stalled 7.Kd1 probe. A deferred branch has no outcome.

## Follow-up tests

The [other two seventh moves](other/) now have plans with ten open histories after 7.Kxe2 and three after 7.Bxe2. Under 7.Nxe2 we checked whether changing Black's earlier moves would avoid the two lines at move 16. All four workers ran resident CUDA scout with negamax128 and successive budgets of 96k, 640k and 4.1M. We assigned every fourth history in sorted UCI order to each worker. The screens generated all legal White replies to each considered Black move.

| Screen | Black candidates | White replies | Black wins | White wins | Unresolved | Black candidates ruled out |
|---|---:|---:|---:|---:|---:|---:|
| [Eight decisions from move 8 through 15](switch/) | 114 | 1,107 | 679 | 129 | 299 | 52 |
| [After 18.gxf4](gxf4/) | 12 | 192 | 37 | 12 | 143 | 2 |

For example, 9...Ra8 is the only Black choice that survives the first screen after 8...Rc8 9.Rxa7. In the second screen, both bishop moves 18...Bg7 and 18...Bh6 allowed a verified White win. No Black choice in either screen had a win against every reply. Each `signs` file records the history, side-to-move sign and proof nodes. The second screen includes a parallel CPU pilot with five-piece exits. Its return codes and estimates in `stats` cannot certify any outcome.

Run `bash "$d/scan.sh" "$t/bin" "$t/scans"` to regenerate the assignments, replay all trees under both checkers and recreate the coverage and missing lists. To regenerate the searches, run each subdirectory's `survey.sh` with a week binary directory, a rank from 0 to 3, a new output directory and a resident GPU service directory. For `gxf4` insert the [pilot binary directory](../strike/ten-g3/pilot/) after the week binaries and set `WDL` to local antichess table directories.
