# White safety after 19...Ne4

White can avoid losing after **19...Ne4** in the [15...a6 history](../../) of the 1.c4 c6 line. The strategy starts **20.fxe4**. Against **20...e5** it continues **21.Rh2**. Combining the results below with the [19...Ng4 check](../pawns/closure/) and the fifteen earlier White wins leaves **19...Ne8** as the last reply to 19.Nh3 in this line at this stage. The safety result allows a win or a draw for White.

```text
After 19...Ne4 20.fxe4 e5 21.Rh2

8  . . k . . b . r
7  . . . . p p . p
6  . . . . . . . .
5  . . . . p . . .
4  . . . . P . . P
3  . . . . . . . N
2  P . . K . . P R
1  R . B . . . . .
   a b c d e f g h   Black to move
```

The seven new replies share a single policy. Two king moves give a useful illustration of compulsory captures. After **21...Kd7 22.Nf4 exf4 23.g3 fxg3** Black takes the pawn normally. The seed against **21...Kd8** plays **23.g4** and Black takes on the same square en passant. After **21...Kb7**, **21...Kb8** or **21...Kc7** the seeds play **22.a4**. The other two start **21...e6 22.a3 Bxa3 23.Rxa3** and **21...Bh6 22.Kc3 Bxc1 23.Rxc1**.

## What was checked

Both the mailbox and bitboard verifiers accepted the [move stream](ne4.zst) from [seven full histories](roots.sh). They independently traversed [48,347,458 states, 32,357,593 White choices and 166,713,893 Black moves](ne4.stats). They require a White move wherever needed, examine every legal Black response, and reject a terminal position that loses for White. A repeated board already in the strategy has the same obligations. The stream carries no trusted endgame exits. Safety survives earlier draw adjudication along the strategy.

[ne4.sh](ne4.sh) checks the full parent. It verifies the [earlier safety result against 21...f5](../pawns/closure/rise.sh), sixteen compact wins, one winning graph and the seven new safety histories. Two independently generated joins cover the resulting 25 boundaries through two White choices and 26 Black responses. The surrounding history is fixed. No transposition to an earlier opening is assumed.

## Reproduce offline

The quick check needs a C++23 compiler, Bash and zstd. Run from the repository root on Linux. No tables or GPU are required. The second block runs the full parent. The original forest verifiers can also replace the compact verifiers.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rise
t=$(mktemp -d)
bash "$d/../king/forest/build.sh" "$t/forest"
bash "$d/check.sh" "$t/forest" "$t/checks"
POLICY_STATES=52000000 bash "$d/quick.sh" ne4 "$t/checks" "$t/quick"
```

```bash
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/../pawns/closure/build.sh" "$t/join"
bash "$d/ne4.sh" "$t/week" "$t/forest" "$t/join" "$t/white" "$t/all"
```

## Search and cost

The seven [selected guarded searches](plans.tsv) expanded 99,121,873 nodes in 51.28 seconds summed across runs. The [first proposer](../king/forest/) stopped at its 9 million record limit. [bulk.sh](bulk.sh) combines the indexed endgame queue with exact larger board records, retaining the same symmetry rules at four pieces and fewer. It recovered the reached set by replaying the initial prefix. It then reached 47 million records and resumed from the new prefix. Every byte of both prefixes remained provisional until the independent checks finished. [check.sh](check.sh) adapts both compact visited sets to support larger positions without discarding the board identity.

[Timings](times.tsv) are wall seconds for individual single-threaded commands on a shared GB10. The final proposer read the growing second prefix and the bitboard verifier read the growing final stream, so the entries overlap. The compact checks used at most 2,167,104 KiB RSS with a 94.5 million state budget. This accounting excludes compilation, failed seed trials, older proofs and their replay. It cannot establish a CPU versus GPU speedup.

For optional regeneration, set `WDL` to locally available table paths as in the [pilot](../../../../../../../recovery/strike/ten-g3/pilot/). The script runs each stage sequentially, compares the final stream byte for byte and calls both verifiers. Different table coverage may change the search.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$p/build-policy.sh" "$t/policy"
bash "$d/regenerate.sh" "$t/pilot" "$t/policy" "$t/regenerated"
```
