# A complete Black strategy after 1.b4

The [verified proof](proofs/b4-whole.dag.gz) starts with **1...c5**.
All White moves are covered. After **2.bxc5 a5 3.c6 Nxc6**, we
reconstructed the last three large Black wins against **4.g3**,
**4.d3** and **4.Ba3**. This is a reproduction, assisted by opening
hints and some endgame lookups. The result already appears in the
[Antichess Solution Explorer](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6)
and the [Watkins proof collection](https://github.com/niklasf/antichess-tree-server).
The [earlier experiment](LAYERED.md) covered 17 of the 20 legal fourth
moves, including 4.Nh3 and 4.g4. The last branch to close was **4.Ba3**.

| Branch | Expanded nodes | Distinct exact states | Black choices | Maximum plies |
|---|---:|---:|---:|---:|
| [4.g3](proofs/b4-g2g3.dag.gz) | 4,283,773 | 1,498,505 | 634,169 | 92 |
| [4.d3](proofs/b4-d2d3.dag.gz) | 979,999,800 | 2,219,481 | 965,931 | 116 |
| [4.Ba3](proofs/b4-c1a3.dag.gz) | 107,451,142,826,930 | 2,001,142 | 981,109 | 150 |
| [Whole 1.b4](proofs/b4-whole.dag.gz) | 107,429,241,586,431 | 6,580,883 | 2,957,507 | 156 |

Use [the standalone checker](STRATEGY.md) to verify these numbers.
The 4.g3 row includes [two rounds of shortening](ECONOMY.md).
Distinct states include side and the exact en passant field. The sizes
of trees, state sets and browser indexes have different meanings.

## What worked

The [split script](splitdag.sh) can take a candidate Black move and
search **all** White responses, try a position directly, or revisit all
unresolved trials from an earlier wave. Its Black proof searches and
White counterproof probes use different targets. Neither a horizon cutoff
nor a resource failure settles a position. The checker recomputes legal
moves without trusting a proposed continuation.

[Composition](paths.cpp) collects verified fragments into a prefix tree,
selects one Black strategy, and requires every White reply. We share a
fragment across equivalent prefixes only when the board, turn, en passant
field and remaining quiet allowance agree. For 4.g3, forced captures in
different orders led to the same required work. Reusing the covered
orders and searching the others gave a [plan](lift.sh) of 1,003
fragments. The assembled 5,511,390-node tree passed separate replay.
Minimization inside this graph reduced its size to 4,893,340.

Some Black decisions were manually selected using individual hints in
the public explorer. Other candidates came from enumerating legal
moves, measured search effort and independent White counterproofs.
We saved exact search inputs in [a manifest](focus-inputs.tsv).
The [advisory paths](advice.lines) are Black branches we avoided after
spot checks of the [public antichess tablebase](https://tablebase.lichess.ovh/antichess?fen=8/3k4/6p1/p3P3/8/8/P7/5N2%20b%20-%20-%200%2024)
and transpositions. Their order is for reproducibility only. They are
never used to close a proof edge. Every strategy must justify all
moves from the rules alone.

### Reusing solved positions

The [reconnection experiment](attach.cpp) tries a bounded search
to reach states already present in a verified strategy. It closed
eight isolated work items in [107 attempts](attach.csv) over four
[fixed snapshots](attach-summary.csv). These attempts overlap.
Each success went through standalone replay.

For deeper reuse, a [mapped index](seed-dag.sh) supplies closed
strategies directly during [live graph search](discount.cpp). The
initial 4.d3 pool held 1,811 trees and 10,198,091 node occurrences.
One stubborn position after 16.Re1 (row 5 of stageseed1) became an
822,603-node proof in 717,157 expansions with 163 successful lookups.
A later union of 8,984 locally verified trees had 35,445,021 occurrences
and filled 4,113,377 index entries. The lookup key includes the full
bitboards, turn and en passant field. Since the prior history can
differ, only a full replay can validate reuse.

The winning change for the final 4.d3 gap was to go **back up the
line** with this richer pool. Four of six ancestor retries succeeded in
stagegraph16. The shallowest successful one replaced the whole disputed
suffix with a 463,042-node proof. A [frozen plan](joins/complete-d2d3.plan.gz)
joins 1,645 fragments. It includes one [compact stream](STRATEGY.md)
for a subproof of over a billion expanded nodes. The assembler could
then find cheaper choices in the combined graph. The final check
established a 979,999,800-node expanded strategy in fewer than one
million UCI decisions.

### Reopening 4.Ba3

After 4...a4 5.Bxe7 Ngxe7, we assembled independent Black wins on
[6.d3 and 6.d4 Nxd4 7.Qxd4 Qa5 8.Qxd7](STRATEGY.md). For the latter,
a companion search used public Syzygy information to guide some
endgame choices. The resulting proof, spanning 110 trillion expanded
nodes, verifies without any tablebase. A [frozen cut](joins/complete-ba3-qd7.plan.gz)
specifies exactly which 122 fragments entered that reconstruction.

On 8.Qxg7 we used a [combined index](fuse.cpp). Each entry stores a
complete position and a pointer into a stream of children. Each move
in the stream borrows its successor's child range. This keeps the
number of records proportional to the DAG. The first index drew on
14,783 earlier proofs including 22 DAGs, representing 9,874,486 unique
positions before minimization. Nonterminal strategies occupied
4,929,996 slots. A later index with 16,431 inputs including 39 DAGs
covered 10,416,929 positions and filled 5,116,828 slots. A collision
can discard a strategy. All bitboards, turn and en passant must match
before reuse.

During search, the [closed cache](closed.sh) can reuse a Black strategy
at another quiet depth. Only completed target wins are admitted. A
different history or clock can invalidate any candidate, so we always
replay. The [frozen version](frozen.sh) also remembers which move
proved the win at the instant of closure. Selecting a different
winning move at extraction can create a back-edge to a state proved
later, leading to an invalid circular argument.

For example, at the first input of stageb87, both stagegraph47 and
stagegraph55 expanded **275,641,396** nodes and stored 417,149,071
slots. Both had 44,546 imports and 3,044,297 live cache hits across
solved positions. The earlier extraction hit its guard and produced
no certificate. Freezing the witness produced a **10,269,330,309**
node proof with 97,757 distinct states and 48,162 Black choices.
The second run had a higher slot ceiling. Neither trial reached
the lower ceiling. The exact match in search counters is useful
evidence that extraction was the difference.

At [12.gxf3 in the public explorer](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_Ba3_a4_Bxe7_Ngxe7_d4_Nxd4_Qxd4_Qa5_Qxg7_Qxe1_Qxf8_Qxf2_Qxe7_Kxe7_Nf3_Qxf3_gxf3) we saw
12...Ra5 after independently testing both 12...Ra5 and 12...a3.
We kept searching the latter with 13.Nxa3 Rxa3. This comparison
does not establish whether the alternative had been solved before.

### The last three replies

Our 12...a3 alternative continued 13.Nxa3 Rxa3 14.f4 Rxa2
15.Rxa2 b5 16.Ra6 Bxa6 17.f5 f6 18.h4 h5. Three obligations remained
after **19.Bh3**, **19.Rh3** and **19.c4**. The stagegraph80 trials
at rows 3 through 5 closed them. Each used the late index, frozen
witnesses, move permutation 9, scale 6, slack 0, a 100-ply limit and
93,800,000 slots with a 21-bit live table. The verified sizes were
16,851,769,228, 20,660,033 and 996,290,598 expanded nodes respectively.

This also required earlier work on sibling lines. The 13...Rxa3
14.Rb1 case used a wide search on stageb91 with a quiet limit of
25, 235 million slots, 21 cache bits, scale 8 and slack 1. A companion
search suggested these settings and the useful permutation 9.
For 4.d3, the [17-ply experiment](relay17.sh) reused settings from
another worker on four [positions](relay17.lines). The 64-bit
bounds with 180 million slots, 21 bits, scale 9 and slack 3 established
[two wins](branch17.csv).

A [frozen assembly plan](joins/complete-c1a3.plan.gz) combines
1,143 fragments for 4.Ba3. We then [joined](whole.sh) 40 pieces
of evidence across the whole opening. Re-optimizing over the union
of 6,601,724 states gives a smaller expanded tree than the stand-alone
4.Ba3 strategy. This is possible because the larger pool offers
additional winning choices even in the 4.Ba3 variation. The final
join and independent replay took 34.94 seconds at 2,376,896 KiB peak
RSS on a GB10 system. See the [record](whole.csv).

### Work performed

The [raw records](focus.csv.gz) cover 45,390 worker trials in 288
waves on two Arm GB10 systems. They represent 29,582 distinct UCI
prefixes. Different prefixes can reach the same position. The
[cache records](seeded.csv) include 719 trials. The six rejected
candidates failed to produce an accepted certificate.

| Outcome | Trials |
|---|---:|
| Black win with JSON proof | 16,659 |
| Black win with compact DAG proof only | 63 |
| White win with JSON counterproof | 3,394 |
| Unknown | 25,268 |
| Rejected | 6 |

The workers reported 375,628,821,693 expansions and 101,547.384
summed elapsed seconds including checks. Their largest individual
peak RSS was 25,021,440 KiB. These measurements cover the focus
waves only. They omit earlier opening searches, assembly, pool builds,
companion workers and follow-up minimization. Summed worker durations
can overlap substantially. The jobs were checkpointed and many
retries were redundant by design. These are campaign totals, unsuitable
for a CPU versus GPU speed comparison. No power samples were recorded.

### Two controlled comparisons

In a 24-position experiment we tested the effect of discounting the
sum of siblings. For nonnegative finite child costs, replace their
sum by `max + ceil((sum - max) / k)`. The maximum prevents a difficult
child from disappearing into the discount. The implementation solves
for the exact inverse child threshold, reserves infinity for decided
states, and exercises the arithmetic with `--test`. Each run used
210 million slots, 23 cache bits, scale 6, slack 0 and a fixed
100-ply horizon.

| Wave | Arithmetic | Wins out of 24 |
|---|---|---:|
| stageprobe | Reference DAG | 2 |
| stageunit | Saturating, k = 1 | 4 |
| stagehalf | Saturating, k = 2 | 3 |
| stagequarter | Saturating, k = 4 | 5 |

In a second experiment each of 39 difficult prefixes under 4.Ba3
received 145 million slots, 21 cache bits, scale 7, slack 3 and a
quiet-layer limit of 20. The settings were identical apart from
enabling the frozen 4.Ba3 pool. Repeated FENs were retained in both
runs. There were 29 distinct roots.

| Wave | Verified wins by prefix | Distinct wins | Expansions | Sum of elapsed seconds |
|---|---:|---:|---:|---:|
| stagecold | 6 | 4 | 2,715,617,160 | 501.45 |
| stagegraph8 | 12 | 6 | 2,354,567,079 | 533.08 |

The extra coverage came at a cost. In one jointly solved case, the
cold strategy had 738 nodes while the seeded one had 13,543. These
were CPU jobs running alongside other experiments. Summed elapsed
times exclude construction of the pool and cannot be treated as
whole-program wall time or a hardware speedup.

## Reproduction

For standalone verification, run from the repository root

```sh
s=bench/hard-search
"$s/check-dag.sh"
"$s/replay-dag.sh" >build/verified.csv
diff "$s/strategy.csv" build/verified.csv
```

For full searches complete [the prior runs](LAYERED.md) first on
Linux with GNU time, GNU xargs, taskset, Bash and a C++23 compiler.
Run from the repository root on a GB10 with at least 80 GiB of
available memory, or reduce the number of simultaneous workers.
A single 968-million-slot trial may reserve about 30 GiB.

```sh
s=bench/hard-search
CORES="0 1" "$s/focus.sh"
"$s/focus-records.sh"
"$s/attach-records.sh"
"$s/bridge.sh"
CORES="0 1" "$s/leverage.sh" 1
CORES="0 1" "$s/leverage.sh" 2
"$s/leverage-records.sh"
/usr/bin/time -f '%e,%M' "$s/whole.sh"
```

Each wave has an input list, one CSV per completed search, and a
standalone replay record for every accepted proof in the build
directory. Reuse a build directory only with unchanged inputs.
The [record collector](focus-records.sh) checks each accepted row
against its replay. The [earlier report](LAYERED.md) gives details
of the layered algorithm.
