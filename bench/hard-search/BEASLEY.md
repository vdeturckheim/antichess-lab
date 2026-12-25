# One more closed reply after 1.h3 Nh6

The lab now has complete Black strategies against **16 of 19** second moves,
up from [15 of 19](README.md). The addition is **2.g4**, which took 78
verified fragments to assemble. Independent replay counted 710,358
expanded nodes, 261,468 distinct positions and 112,353 Black decisions.
Maximum height was 92 plies. The verifier's conservative quiet bound was 37.

**1.h3 remains incomplete here.** Three obligations survive at move two
under this defense, 2.c3, 2.f3 and 2.g3. This is a reproduction study.
The [public explorer](https://antichess.onrender.com/#pgn=h3_Nh6) already
documents this opening. We consulted it for moves and search targets.
The repository contains our own searches, move streams and measurements.
No public tree was imported.

## Why a deeper split helped

The [2.g4 line](https://antichess.onrender.com/#pgn=h3_Nh6_g4_Nxg4_hxg4_f5_gxf5_g6_fxg6_hxg6_Rxh8_Kf7_Rxf8_Qxf8_e3_b5_Bxb5)
led to a bottleneck after 9.Bxb5. We enumerated Black's choices and
White replies, then searched for White counterproofs against the
unresolved branches. Trial group ash17 closed 30 White wins in 41
attempts. A single White proof was sufficient to discard the corresponding
Black choice. Failure to find such a proof established nothing.

One surviving plan was 9...g5 10.Bxd7 Nxd7. The first split resolved 20
of 22 White replies. 11.Ke2 fell to a larger search. At 11.Ne2, direct
attempts exhausted even 322 million slots. After splitting again, only
12.b3 blocked the 11...Rb8 plan. Follow 12...Rxb3 13.cxb3 Qg8.
In the final split, 14.e4 needed 16,666,948 expansions in ash37 trial 4.
That fragment replayed in 19,574 expanded nodes. This line illustrates
how moving the search root past a forced capture can change the budget
needed to find the rest of a proof. The final strategy covers *all* legal
White deviations, including those before turn nine.

## Other independently closed branches

Each row gives complete Black wins for White replies at the stated
position. The lower rows assume the earlier unresolved reply and the
specific following Black move. They do not close those parents.

| Position | Closed | Remaining White move |
|---|---:|---|
| [2.c3 Na6](https://antichess.onrender.com/#pgn=h3_Nh6_c3_Na6) | 19/20 | 3.Qa4 |
| 3.Qa4 Nb4 | 3/4 | 4.Qxb4 |
| 4.Qxb4 b6 | 1/2 | 5.Qxb6 |
| 5.Qxb6 cxb6 | 17/18 | 6.f3 |
| [6.f3 e6](https://antichess.onrender.com/#pgn=h3_Nh6_c3_Na6_Qa4_Nb4_Qxb4_b6_Qxb6_cxb6_f3_e6) | 16/17 | 7.h4 |

The next target is [7.h4 Qxh4 8.Rxh4](https://antichess.onrender.com/#pgn=h3_Nh6_c3_Na6_Qa4_Nb4_Qxb4_b6_Qxb6_cxb6_f3_e6_h4_Qxh4_Rxh4).
After 8...Ba3 we closed 9.Nxa3 and 9.bxa3. The 9.Rxh6 branch resisted
both 9...Bxb2 and 9...gxh6. Revisit the earlier choice 6...e6 in
parallel with deeper splits. Other targets came from the explorer's
[2.c3 Na6 3.f3](https://antichess.onrender.com/#pgn=h3_Nh6_c3_Na6_f3_Ng4_fxg4),
[2.g3](https://antichess.onrender.com/#pgn=h3_Nh6_g3_Ng4_hxg4_g5_Rxh7_Rxh7)
and [2.f3](https://antichess.onrender.com/#pgn=h3_Nh6_f3) lines.

Some successful subroots are large. After 5...cxb6 the alternative
6.Kd1 has a 4,303,256-node proof in 82,400 positions. The separate
2.f3 e6 3.b4 Bxb4 4.g4 strategy expands to 2,377,703 nodes in 135,105
positions. We include both in the archive.

## Replay without running the search

From the repository root, run the following on Linux with C++23 and gzip.

```sh
bench/hard-search/beasley-replay.sh
```

[The manifest](proofs/h3/verified.csv) lists 73 separate roots as UCI
paths starting **after 1.h3**, row six of `tests/harder.fen`.
[The compressed stream](proofs/h3/choices.uci.gz) concatenates 344,475
Black decisions in manifest order. The choices column gives the line
count per root. Every archived strategy was decompressed, split and
independently replayed. The array-based [checker](check-dag.cpp)
reconstructs all legal White moves, checks each Black choice, rejects
cycles and enforces a conservative 100-ply clock bound. The checker
takes no search table as input. Counts across roots can overlap.

## Experiment record

One ASUS GX10, Arm CPU, GCC 13.3, C++23, native optimization. Groups ran
concurrently with changing core allocations and other workloads. These
are search observations, unsuitable for comparing device throughput.
We ran 43 groups using the frozen proof-number search, shallow reset
layers for screening, independent White probes and a shared proof index
built from 739 verified fragments in groups 1, 2 and 6.

| [Recorded trials](proofs/h3/trials.csv.gz) | Count |
|---|---:|
| All attempts / distinct UCI paths | 4,566 / 4,423 |
| Black proofs / White counterproofs | 2,706 / 30 |
| Unresolved | 1,830 |
| Summed search expansions | 36,275,963,712 |
| Summed worker elapsed time including verification | 13,378.14 s |
| Largest recorded solver RSS for one process | 9,436,160 KiB |

`graph` rows passed independent DAG replay. `loss` rows passed independent
White-strategy replay. Outcomes are relative to Black to move at each
trial root. The recorded proofs include repeated paths and alternatives
with different search settings. Only selected composed roots are shipped.
An `unknown` row is inconclusive even if the heuristic counters saturated.

To rerun on Arm Linux from a clean build directory, use GNU xargs,
taskset and GNU time. Adjust CORES for the available CPU set. Reserve
about 11 GiB per concurrent worker plus system headroom.

```sh
CORES="0 1 2 3" bench/hard-search/beasley.sh
AUDIT=1 bench/hard-search/beasley.sh
diff bench/hard-search/proofs/h3/verified.csv build/beasley/verified.csv
```

The script serializes groups and parallelizes their trials. It reuses
completed trial CSVs on restart. In the live run we processed some of
group 42 in reverse order in parallel to shorten the queue. The input
audit regenerated all 43 task lists and compared them to the actual
trials. Worker times will vary. For an x86 build change `-mcpu=native`
to `-march=native`. The verifier needs neither flag.

## Follow-up on 2.c3

**2.c3 remains incomplete.** After 3.Qa4 we continued from the 8.Rxh4
position above. One candidate now has two distinct unresolved positions.
The [62 additional certified siblings](proofs/h3-c3/verified.csv) replay
individually, with 12,107 decisions and 86,902 expanded nodes in total.
This continues the earlier archive and includes no claim that either
remaining position actually wins for Black.

Follow 8...Ng4 9.Rxh7 Rxh7 10.fxg4 e5 11.Nh3 Rxh3 12.gxh3 e4
13.Kf2 e3 14.dxe3 f5 15.gxf5 g6 16.fxg6 d6. All White deviations
through move 16 have certificates. We closed 14 of 17 White choices
on move 17. The three others lead to the following two conditional tasks.

* 17.Kg2 or 17.Kg3 Bxh3 18.Kxh3 reaches
  `r3kb2/p7/1p1p2P1/8/8/2P1P2K/PP2P3/RNB2B2 b - - 0 18`.
* 17.g7 Bxg7 18.Kg2 or 18.Kg3 Bxh3 19.Kxh3 Bxc3 20.bxc3 reaches
  `r3k3/p7/1p1p4/8/8/2P1P2K/P3P3/RNB2B2 b - - 0 20`.

The king captures transpose after each bishop sacrifice. The archive
includes White's alternative bishop captures on h3 and the alternative
knight capture on c3 once each for identical roots. Solving these two
tasks would still require assembling and replaying the entire strategy.
A refutation would require a different earlier Black choice.

The [39 new trial groups](proofs/h3-c3/trials.csv.gz) recorded 6,435
attempts on 6,379 UCI paths, 32,046,171,889 expansions, 3,306 verified
Black wins and 3,129 inconclusive attempts. Worker times summed to
10,691.20 seconds. Peak individual solver RSS was 10,872,448 KiB.
We tried deeper forced splits and a fresh exact-position index from
1,468 checked 2.c3 fragments. Trials reused earlier proof files.
Some large queues were processed from both ends.

Replay directly, then optionally rerun the follow-up from completed
`beasley.sh` checkpoints. Input regeneration matched all trial lists.

```sh
bench/hard-search/beasley-replay.sh h3-c3
CORES="0 1 2 3" bench/hard-search/beasley-c3.sh
AUDIT=1 bench/hard-search/beasley-c3.sh
diff bench/hard-search/proofs/h3-c3/verified.csv build/beasley-c3/verified.csv
```
