# Changing the move before a promotion race

The initial Kf6 study narrowed the position to three unresolved king
replies after 29.Ne2. White's plan against those replies was to play
30.Nd4 exd4 31.exd4. There are 26 possible Black replies across those
three histories. This experiment starts from the [29...Kf7
proof](../hold/README.md), then reuses decisions on exact transpositions
into the other two histories. A transposition supplies a *candidate*
move. Each final game history needs separate repetition and clock checks.

## The bottleneck

The provisional union comprised the five earlier wins from
[28.Rxh3](../../README.md), the 29...Kf7 proof, the four forced rook
captures from [the knight trade](../README.md) and the two additional
31...Kf7 and 31...Kf5 responses after 29...Kg6. Those two were obtained
like the four-piece pilots in the 29...Kf7 study, with 2.8 million slots,
profile 14 and scale 6, suppressing quiet White pawn moves. The only
remaining gaps were **31...g4 after 29...Kg6** and **31...g4 after
29...Kg7**. The partial union reached 2,580,793 states. It omitted
nothing at the 29...Kf7 parent.

In the first gap White plays **32.Rh8**. That offers Black nine replies.
The [32...Kg7 study](../pair/) covers one. The others were handled with
the cached guide in [forest.cpp](../hold/forest.cpp), except for
**32...g3**. The ordinary direct search after 32...g3 chose **33.d5**.
It was still exploring a king promotion by Black followed by a second
promotion by White when stopped. Four [attempts](search.tsv) reached
16,620,508 proposed White decisions without completing the strategy.
Later attempts restored earlier work. The decision totals are cumulative.

**33.Nd5** changes the race. For example, after **33...g2 34.Kc7 g1=K
35.Re8 Kf1 36.Nf6 Kxf6** Black has two kings but White has already
shed the knight. The pilot looked for a strategy in which White could
avoid all voluntary pawn moves at six pieces until it reached a known
five-piece exit. It searched 201,227 nodes, used 563,287 slots and wrote
1,899 approach histories with 1,722 distinct White decisions. No exit or
pilot label certifies a win. The next step completes all those exits.

The first guide stopped at a missing KRNPvB lookup. After adding the
[public table files](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/),
KRNPvB.gtbw (25,541,392 bytes) and KRNPvB.gtbz (415,888 bytes), we
resumed at 2,915,901 choices. The first complete proposal failed the
quiet-move clock check. With a 96-ply target the graft pass changed
29 choices using already present continuations. It left 192 local
problems outside the reachable root strategy. Both independent verifiers
accepted the smaller proposal, with 4,738,518 states, 3,068,011 moves
and longest path 180 plies.

Merging the nine replies after 32.Rh8 in the order ...g3, ...Kh6,
...Kh7, ...Kg7, ...Kf7, ...Kf6, ...Kf5, ...Kg5, ...Kh5 produced
7,283,265 states, 4,601,508 moves and a maximum of 192 plies. A partial
join at 28...Kf6 now stopped at just one position, after 29...Kg7
30.Nd4 exd4 31.exd4 g4.

## Another rook move

The second gap uses **32.Rh5**. The same 33.Nd5 tactic after ...g3
can sidestep the difficult 32.Rh1 g3 33.Ra1 line. We generated a
five-piece plan for each Black reply to 32.Rh5. The exception to the
quiet pawn restriction was 32...Kg6, where the smaller restricted run
ran out of slots. See the [per-position counts](pilot.tsv).

## Repeating the planning step

Build the pilot and hold binaries using the [hold guide](../hold/README.md).
Set WDL to a colon-separated list of local table directories. Let
WEEK_BIN point to the standard week executables. No table files are
distributed here.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kf6/reunion
bash "$d/plan.sh" "$WEEK_BIN" "$t/tools" "$t/plans"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
a=$(cat "$t/plans/nd5.root")
b=$(cat "$t/plans/rh5.root")
"$t/pilot/finish" "$a" "$t/plans/nd5.plan" 35000000 "$t/a"
"$t/pilot/finish" "$b" "$t/plans/rh5.plan" 42000000 "$t/b"
```

The script regenerated both original plan files byte for byte in
4.32 seconds on a shared GB10 host. Search output and timing can vary
with the available distance-to-zeroing tables. These commands use
the current completion tool starting with installed tables. The
recorded 33.Nd5 run used the earlier checkpoint adapter for the initial
interruption. To retry a completed draft with the quiet-move repair,
run the following. Every output still needs independent replay.

```bash
PILOT_RESUME_MOVES="$t/a/1.dag" PILOT_GRAFT=96 \
    "$t/pilot/finish" "$a" "$t/plans/nd5.plan" 24000000 "$t/a2"
```

## Rescuing complete subtrees

The 32.Rh5 guide run reached its 42-million-step limit after
8,578,718 moves. Its first incomplete path ran through **32...Kg6
33.Rh8 Kf7**, then another promotion race. The [prefix
reader](../race/recover.cpp) recovered the complete strategies for
32...g3, ...Kf6, ...Kf7 and ...Kf8. Their decision counts overlap
because they share positions.

After 32...Kg6 33.Rh8 the board is identical to the board after
32.Rh8 in the other king line. The clock here is two plies higher.
The program can reuse every choice below that board, but only the
complete history replay can check whether the higher clock makes
a difference. To connect the edge, supply one known move stream
from 33...Kh6 under the new history. All nine replies to 33.Rh8 are
still required. They come from the 32.Rh8 proposal at the other root.

We ran the cached guide on the four remaining replies, in the order
...Kh7, ...Kh8, ...Kg8, ...Kh6. The first, second and fourth finished
within 5.4 million steps each. The third needed a restart from the
978,513-choice prefix.

Restarting the full 32.Rh5 search did not finish after another
56 million steps and 19,280,088 cumulative choices. Restarting the
isolated 32...Kg8 plan also failed, after 4,804,714 choices. Instead,
**lowering the pilot cutoff from five to four pieces** produced a plan
in 54,287 slots and 32,807 expansions. Its guide pass finished in
37.36 seconds, with 1,117,948 choices. The verifier still needs to
check any parent built from these pieces.

To rerun this focused search from the plans directory use the following
commands. They start from 32...Kg8, with White to move.

```bash
k=${b}h3h5g7g8
SLOW_PAWNS=1 PILOT_PRUNE=6 "$t/tools/pilot" \
    "$k" 4 1800000 14 6 >"$t/kg8.plan"
"$t/pilot/finish" "$k" "$t/kg8.plan" 16900000 "$t/kg8"
```

## Final assembly

[The source histories](assembly.keys) are listed in the order used by
[merge.cpp](../hold/merge.cpp). The first two supply 31...g4 in the
29...Kg6 line and the 29...Kf7 strategy. The next eleven cover the
other known branches. Entry 14 supplies the transposition route via
33.Rh8. The next four are the recovered branches. The final four
use the independent guide runs, substituting the four-piece plan
against 32...Kg8. The merge preserved the first White move on each
of 15,271 disagreements. It took 21.49 seconds and peaked at 451,456
KiB on a shared GB10.

The [finished archive](choices.zst) is the merged policy. The initial
donors with overlapping positions, interrupted guide runs and table
files are omitted to keep it small. Exact replay uses the archive.
The commands above reproduce the two critical planning tasks. Different
table sets and move policies can lead to different search trees.

[The timing table](search.tsv) reports elapsed and user CPU seconds
and maximum resident memory in KiB. An over-budget guide reports one
extra step. The [four remaining replies](forest.tsv) have separate
rows since the guide retains a cache from one root to the next.
Counts at interrupted roots include all choices restored from the
earlier prefix. They cannot be added to estimate the final tree size.
