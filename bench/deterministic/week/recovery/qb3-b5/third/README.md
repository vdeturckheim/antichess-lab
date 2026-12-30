# Seven losing alternatives to 3...Nb4

After **1.c4 Nc6 2.Qb3 b5 3.Qxb5**, Black has 22 legal moves. The
position is also reached by **1.c4 Nc6 2.Qa4 b5 3.Qxb5**. We screened
all 21 alternatives to 3...Nb4 on one CPU thread and found seven
forced White wins. Each was checked from both move histories.

| Black move | Winning White reply | Tree nodes per history |
|---|---|---:|
| 3...a5 | 4.Qxa5 | 1,576 |
| 3...a6 | 4.Qxa6 | 1,242 |
| 3...Rb8 | 4.Qxc6 | 497 |
| 3...Nb8 | 4.Qxb8 | 196 |
| 3...e5 | 4.Qxe5 | 133 |
| 3...e6 | 4.Qxc6 | 267 |
| 3...f5 | 4.Qxc6 | 423 |

No alternative yielded a complete Black proof in these trials. The
[3...Nb4 study](../) remains the first place to spend search time.
Neither second move is settled here.

## One board could rule out 3...Na5

Try 4.Qxd7. White has verified wins against 4...Kxd7, 4...Bxd7
and 4...Qxd7. After 4...Nxc4 choose 5.Qxd8. The two open histories
are identical through 5...Kxd8 6.g4 Bxg4 7.b3, then diverge.

```text
7...Nxd2 8.Nxd2 Bxe2 9.Nxe2
7...Bxe2 8.Nxe2 Nxd2 9.Nxd2

r2k1bnr/p1p1pppp/8/8/8/1P6/P2NNP1P/R1B1KB1R b - - 0 9
```

The position has 19 Black replies. A full White proof would have to
cover all of them and pass independent replay in each original
history. We also tried 7.b4. It gives a similar pair of captures with
the White b-pawn one square farther up the board.

## The other two plans

* **3...d6 4.Qxc6** leaves 23 Black replies. Fourteen have White wins.
  The nine missing replies are 4...Ba6, Bb7, Be6, Bf5, Bg4, Bh3, d5,
  Qd7 and Kd7.
* **3...g5** gives White a choice. On 4.Qxc6 dxc6, twelve of the
  twenty White moves have Black wins. The eight outstanding moves
  are 5.a3, b4, c5, d3, f4, g4, h3 and h4. On 4.Qxg5 Na5 the
  replies 5.Qxa5 and 5.Qxe7 are covered. The six deeper gaps all
  follow 5.Qxg8 Nxc4. The position there also arises via 4...Ne5
  5.Qxg8 Nxc4. Replaying that subtree under 4...Na5 avoids having to
  solve the additional 5.Qxe5 choice after 4...Ne5.

These counts refer to the specified strategies and stopping depths.
Open histories are search tasks. No time limit or tree size gives
them a game value.

## Verification

From the repository root on Linux with zstd and the week dependencies,
run

```sh
week=bench/deterministic/week
d="$week/recovery/qb3-b5/third"
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
bash "$d/rebuild.sh" "$t/bin"
```

The archive `trees.zst` contains 121 TSV records under the Qb3 prefix.
They comprise seven complete refutations, seven White subtrees for
3...Na5, fourteen White subtrees for 3...d6 and 93 Black subtrees for
3...g5. Replay checks full opening FEN equality, enumerates the legal
third moves and runs both the mailbox and bitboard verifiers on all
242 records including the Qa4 prefix. It uses a fresh database and
zero search to recover the three lists in `open` under each prefix.
It also compares the two FENs after the reversed knight captures.

Rebuilding repeats the 46 searches in `selected.jobs`, applies the
saved prefix substitutions for the knight transpositions, compares
the JSON records byte for byte, and runs replay. Each selected job
adds a transformation tag before the six fields of `screen.jobs`.
Those fields give the exact history, target, slot limit, profile,
scale and extraction depth. The matching rows in `measures.csv`
report history, expansions, used slots, trees emitted, deferred
histories and native elapsed seconds. Trials overlap. Times omit
external verification and startup.

Across 577 one-thread CPU probes, the solver reported 1,354,734,796
expansions and 318.570 seconds in total, rounded to milliseconds.
The count includes repeated searches and excludes the verification
rerun. It does not represent unique boards or an opening proof time.
