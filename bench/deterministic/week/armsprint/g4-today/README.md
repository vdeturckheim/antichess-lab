# Two knight promotions in 3.g4

After 1.c4 b5 2.cxb5 d6 3.g4 Bxg4, Black still has **9 of 22**
fourth moves covered. Those nine come from the [census](../census/).
These experiments add signed strategies below open fourth moves. Neither
3.g4 nor 1...b5 follows from them. All counts below describe this bundle
alone. They measure legal choices with complete proofs, not a percentage
of the work needed to finish a game.

## The 4.Bh3 branch

4.Bh3 Bxe2 leaves three captures. Black wins after 5.Qxe2 and 5.Nxe2.
After 5.Kxe2, four attractive pawn sacrifices fail. White wins after
5...a5 or 5...a6 by 6.bxa6 and after 5...c5 or 5...c6 by 6.bxc6.
The double pushes require en passant. The five White certificates in
`refutations` include these four and the counterexample below.

Two more promising approaches converge. We verified each full history
separately, including its clock and repetition context.

* 5...Qc8 6.Bxc8 Nc6 7.bxc6 Rxc8
* 5...Nc6 6.bxc6 Qc8 7.Bxc8 Rxc8

Black has 22 of 24 eighth moves covered in each order. The same two
choices are open. The completed 8.a4 d5 strategy covers all 24 ninth moves,
including the 9.Ra3 subtree. The two remaining lines are especially
sensitive to underpromotion.

* 8.Na3 g5 covers 24 of 25, leaving 9.b4. After 9...Kd7 10.cxd7 d5
  Black wins against 11.dxc8=Q, R, B and K. Only 11.dxc8=N is open.
* 8.Qf1 Kd7 9.cxd7 Nf6 gives the same promotion split on move 10.
  After 10.dxc8=N e5 White wins by 11.Nxd6 (2,940 replay visits).
  Black does win after 11.Nxa7. This rules out 10...e5 specifically.
  Other Black choices remain open.

The two promotion positions have different boards. A proof of one cannot
be assumed to work at the other.

## Other early alternatives

4.e3 Bxd1 5.Kxd1 Nc6 6.bxc6 Qc8 covers 25 of 26. Only 7.Ba6 is open.
With 7...Qxa6, check `open.keys` for the remaining eighth moves.
After either 4.a4 or 4.b3 followed by 4...Bxe2, only 5.Nxe2 remains.
The route 5...Nc6 6.bxc6 Nf6 covers 17 of 23 after a4 and 8 of 22
after b3. This run did not resolve any fifth move for Black after
4.Qc2 Bxe2. Its White-side screening results appear in `sources`.

## Replaying

Use the week tools with `check`, `bits`, `expand`, `join`,
`verify-dag` and `verify-dag-bits`. From this directory run

```bash
bash replay.sh "$WEEK_BIN" /tmp/g4-replay
bash research.sh "$WEEK_BIN" /tmp/g4-row 28
```

Both output directories must be new. The first command uses C++23, zstd,
the public census archive and its codec. No external tablebase or service
is needed. It decodes the compact choices in `wins.zst` and the five
negative JSON trees in `losses.zst`, checks the source trees with two
move generators and adds the White capture above each negative proof.
Then it enumerates legal moves at each selected history and joins available
Black strategies by board. Both DAG verifiers must agree from the full
history before any coverage is counted. The generated `arms` file maps
histories in order to files in `graph`. The last column is the number
of uncovered positions seen during that candidate traversal. It is
strategy dependent. Unverified cases remain open.

The optional second command builds the prefix-aware CPU splitter and repeats
one search from `timing.tsv`. Data rows start at one, excluding the header.
Row 28 reproduced 926,111 expansions, 926,482 used slots and one Black win.
The search used profile 13, scale 4 and no tablebase cutoff. The depth
column bounds the exported frontier, not the proof length. The 95 White
screens in round s used the same engine. CPU times are per-process on a
shared machine with up to four concurrent low-priority searches. Successive
rounds revisit positions. Summed expansions count that work multiple times.

`sources` and `refutations` give full UCI history, result for the side
to move and unfolded visits. `signed` adds distinct states, decisions and
longest path in plies for each verified Black root. `coverage` gives group,
covered and legal counts. Groups overlap. `replay.time` gives elapsed
seconds, user CPU seconds, peak KiB and exit code of the complete replay.


The 260 measurements total 5,552,366,732 expansions and 1,227.77 user
CPU seconds. 2,490 distinct raw histories replayed for 1,851,783 visits.
The grouped tests returned 225 verified and 86 open histories, including
the paired transpositions. Both checks and archive decoding took 16.23 s
together in the recorded run.
