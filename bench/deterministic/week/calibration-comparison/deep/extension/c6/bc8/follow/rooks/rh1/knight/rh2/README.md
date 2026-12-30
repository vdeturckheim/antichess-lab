# The last rook offer under 28.Rg4

In [the 1.c4 c6 line](../../../), **Black wins after 28.Rg4 Rxg4**. The two independent verifiers cover all 19 White replies from the full opening history. Together with the earlier 27 replies, this covers **28 of 29** White choices at this particular position. White still has a separate choice **28.Rh2** after 27...Rg8. The two instances of Rh2 below occur four moves apart.

| Checked root | White replies | Distinct states | Black decisions | Longest continuation |
|---|---:|---:|---:|---:|
| [28.Rg4 Rxg4](connected.sign) | 19 | 6,588,734 | 4,169,003 | 241 plies |
| [30.Rh1](parent.sign) via 30...Rh4 31.Rxh4 Ng5 | 19 after Ng5 | 4,932,517 | 3,163,418 | 238 plies |
| [32.Rh2 gxh2](sign) | 9 | 3,691,662 | 2,371,473 | 275 plies |

The continuation through **29.a4 Rxa4 30.Rh1** was the last gap after 28...Rxg4. The [30.Rh1 assembly](join.sh) uses fifteen direct trees plus four strategies for [32.Kd3](../../../rh1b/remaining/), [32.Rh1](../rook/), [32.Rh3](../rh3/) and 32.Rh2. The [next assembly](connect.sh) combines it with the earlier wins after [29.Kc2 Ng5](../../../re4/) and [30.Ra1 Rxa1](../../../rook.tsv). The same board can have several proved strategies. The joiner favors the shorter continuation per board. Consequently a combined strategy can have a smaller maximum height than one of its inputs. All histories, legal moves, quiet clocks, terminals and cycles are checked again.

```text
After 28...Rxg4           After 32...gxh2           After 33.h6 Ne6

8  . . k . . . . .        8  . . k . . . . .        8  . . k . . . . .
7  . . . . p p . n        7  . . . . p p . .        7  . . . . p p . .
6  . . . . . . . .        6  . . . . . . . .        6  . . . . n . . P
5  . . . . . . . P        5  . . . . . . n P        5  . . . . . . . .
4  . . . . . . r .        4  . . . . . . . .        4  . . . . . . . .
3  . . K . . . p .        3  . . K . . . . .        3  . . K . . . . .
2  P . . . . . . .        2  . . . . . . . p        2  . . . . . . . p
1  . . R . . . . .        1  . . . . . . . .        1  . . . . . . . .
   a b c d e f g h           a b c d e f g h           a b c d e f g h
```

## Why the search changed

The one-shot five-piece pilot at 218 million slots had no complete proposal. We split the nine White replies and obtained a provisional strategy. The first 90 million completion steps produced 16,883,222 stream entries, including 16,230 deferred decisions. A [native diagnostic](frontier.sh) traced every one to **33.Kb2 Ne6**, with 15,655 under 34.Ka1 and 575 under 34.Ka2. The corresponding [17 material classes](material) all had favorable WDL scores. Reaching these positions still left expensive searches for winning moves that reset the clock before a draw. Adding distance-to-zero tables and resuming from the prefix improved coverage, but even 39,369,572 explicit decisions left an incomplete stream.

The effective change was to make the pilot carry more of the search to **four pieces**. On the six difficult king replies, profile 13 at scale 4 produced proposals with a 146-million-slot limit per position. We reused two easy four-piece proposals from profile 14. In the [mixed search](mixed.stats), the first eight king moves shared **1,955,068** Black decisions before any deferred choice. Every deferred decision in that prefix lay under 33.h6 Ne6 34.Kd2 Ng7 35.hxg7 h1=Q. A timeout stopped traversal during that arm, so the later siblings still needed work.

The 33.h6 Ne6 proposal was split again. Four positions after 34.Kb3, Kb4, Kc2 or Kc4 match positions from an earlier king move followed by 34.h6. Their quiet clocks differ by two. [Replay](replay.sh) checks all four pairs before the independent verifiers traverse the new history. For the other five moves, we used the [explicit four-piece searches](final.tsv) after 34.Kb2 Ng7, 34.Kd4 Nxd4, both king moves to d2 and d3 followed by ...Ng7 35.hxg7 h1=Q, and 34.h7. The final pass retained the first 1,955,068 decisions of the mixed run and replaced the plan for the h-pawn. It processed 3,147,547 further guide steps and took **21.86 seconds**, or **99.26 seconds including both checks**. The checkpoint, pilot work and earlier failures are separate costs.

A [paired test](reuse.tsv) started from the same ordered four-piece pilot, tables and budget. Reusing the available prefix took **21.86 s** to write the complete strategy, versus **70.27 s** starting from the pilot alone. Both produced byte-identical proofs. Guide steps fell from 13,534,222 to 3,147,547 and peak memory from 639,616 to 330,304 KiB. The **3.21×** speedup measures completion on this one retry. If the final plan were available from the outset, generating a disposable checkpoint would cost more than the 48.41 s saved.

The [13 contributing pilots](final.tsv) used 320,205,929 expansions in 323.09 summed wall seconds across multiple GB10 CPUs under shared load. This excludes failed branches, transfers and the earlier search used for the checkpoint. [Completion measurements](passes.tsv) include the failed attempts. The four- and five-piece runs differ in profiles, table coverage and budgets. This is a case study in minimizing total proof cost, with no isolated speedup claim.

## Offline verification

From repository root on Linux, using Bash, C++23, zstd and the usual week build dependencies. The first replay checks the highest root. The other three independently audit the intermediate results. These commands need no endgame tables or network.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/rh2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/verified.sh" "$t/week" "$t/connected"
bash "$d/parent.sh" "$t/week" "$t/parent"
bash "$d/replay.sh" "$t/week" "$t/last"
bash "$d/small/replay.sh" "$t/week" "$t/six"
```

To regenerate the two joins instead, use the earlier sibling archives.

```bash
bash "$d/../../../rh1b/remaining/replay.sh" "$t/week" "$t/kd3"
bash "$d/join.sh" "$t/week" "$t/kd3/joined" "$t/p"
cmp "$d/parent.sign" "$t/p/parent/verify-dag.tsv"
bash "$d/connect.sh" "$t/week" "$t/c"
cmp "$d/connected.sign" "$t/c/joined/verify-dag.tsv"
```

[Search reproduction](METHODS.md) describes optional table-assisted regeneration, diagnostics and extraction of subtrees from an incomplete stream.

The [28...Rxg4 join](connect.time) took 106.49 seconds including the two full-history checks and peaked at 1,835,264 KiB. The [30.Rh1 join](parent.time) took 107.28 seconds with peak 1,353,408 KiB. The joins each read previously proved inputs. A fresh verification of an archive is a different measurement. The timing files record wall seconds, then peak KiB, for [28...Rxg4](replay-top.time), [30.Rh1](replay-parent.time), [32...gxh2](replay.time) and the [six smaller decisions](small/replay.time).
