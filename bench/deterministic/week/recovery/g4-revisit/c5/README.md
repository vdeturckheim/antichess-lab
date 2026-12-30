# The two rook sacrifices and 15.Kc3

**Black wins after 15.Kc3 in both lines below.** These are two histories
of one tactical refutation in the [2.g4 study](../). Each position before
15.Kc3 offers White 21 legal moves. This result eliminates one of those
moves in each line. It leaves the evaluations of 14.Rb4, 14.Rd4, 9...c5
and 2.g4 open.

The common line is **1.c4 Nc6 2.g4 d5 3.cxd5 Bxg4 4.dxc6 bxc6 5.Qa4 Qxd2
6.Nxd2 Bxe2 7.Qxa7 Rxa7 8.Nxe2 Rxa2 9.Rxa2 c5 10.b4 cxb4 11.Nc3 bxc3
12.Ra4 cxd2 13.Kxd2 c5**. Two different Black pawns play ...c5 here.

| White gives up the rook | Black takes the non-royal king |
|---|---|
| 14.Rb4 cxb4 15.Kc3 | 15...bxc3 |
| 14.Rd4 cxd4 15.Kc3 | 15...dxc3 |

The captures are compulsory. After either capture the board is
`4kbnr/4pppp/8/8/8/2p5/5P1P/2B2B1R w - - 0 16`. The [strategy](strategy.zst)
covers **all 19 legal White moves**, including all 12 replies after
16.Bb2 cxb2. The full-history [records](verified.tsv) count **7,631,862**
states, **4,835,582** Black decisions and a longest continuation of **256
plies** from 15.Kc3. These numbers describe the resulting proof.

## Check both histories offline

From the checkout root, use the two independent C++23 verifiers and zstd.
The verifier input contains just Black moves. Both regenerate White's
options, check the entire prefix, the terminal results, cycles and the
quiet-move rule. They must agree and reject a deliberately swapped capture.

```bash
week=bench/deterministic/week
d=$week/recovery/g4-revisit/c5
t=$(mktemp -d)
mkdir "$t/bin"
g++ -I. -O3 -std=c++23 "$week/bridge/verify.cpp" -o "$t/bin/verify-dag"
g++ -I. -O3 -std=c++23 "$week/bridge/verifybits.cpp" -o "$t/bin/verify-dag-bits"
bash "$d/replay.sh" "$t/bin" "$t/check" | cmp - "$d/verified.tsv"
```

A final argument `b` or `d` limits replay to the corresponding rook move.
The [roots](roots) contain the full histories before the king capture and
the required first moves. Only the continuation after the capture is shared.

## Why split the search

Ordinary shared DFPN with no tables supplied compact proofs for 12 of the
19 replies. Splitting 16.Bb2 cxb2 separately provided nine more small
proofs for White's seventeenth moves. The hardest nine remaining branches
used a [Black pilot](../../strike/ten-g3/pilot/) with provisional four-piece
exits and pruning through six pieces. The attempt for 17.Ba6 succeeded after
changing profile 16, scale 4 to profile 14, scale 0 and raising the slot
limit. A proposed exit must lead to a full continuation before it can be
used in a certificate.

| Stage | Input Black decisions | Retained | Seconds | Peak KiB |
|---|---:|---:|---:|---:|
| Merge 12 replies at move 17 | 8,234,498 | 4,084,736 | 24.72 | 725,696 |
| Merge 19 replies at move 16, including the preceding result and ...cxb2 | 14,073,686 | 4,835,581 | 31.90 | 813,120 |

The two input columns overlap. Across the 30 separate streams there were
18,223,447 decisions before adding ...cxb2. The [merger](union.cpp) reads
one sibling fully before emitting any of its moves. This preserves choices
first encountered beneath an already shared state. A later path can still
need that choice. It keys boards of up to 14 pieces by occupancy, ordered
piece types and colors, side and en passant. A shared candidate can still
have a history or quiet-clock problem. Only both final checks establish
the result.

Direct table completion for 17.Bd3 and 17.Bh3 produced 1,324,167 states
apiece. The split alternatives used only 1,822 and 1,587 states. This
comparison concerns certificate size for two branches. It cannot establish
a general search speedup.

## Optional regeneration

The small streams and pilot plans are included separately. Their generation
used local antichess tables. Set `WDL` to the absolute colon-separated table
directories for regeneration. Table coverage can affect the exact generated
moves. The offline check above requires no tables or GPU.

```bash
p=$week/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
bash "$d/rebuild.sh" "$t/bin" "$t/pilot" "$t/rebuilt"
```

Set `SEARCH=1` to rerun the nine pilots using [their parameters](pilots.tsv)
instead of the archived proposals. The rebuild checks that the resulting
strategy matches the shipped stream before replay.

## Measurements

All files are headerless. The labels s16 and s17 identify the White move
number. Timing rows report elapsed seconds, maximum resident KiB and exit
status. Measurements include concurrent activity on one Linux GB10 worker.

- [split.tsv](split.tsv) contains selected depth-four DFPN runs with batch,
  index, history, side, slots, profile, scale, split depth, proof and
  disproof numbers, reuse, expansions, used slots, retained fragments,
  gaps, internal seconds and the timing triple.
- [pilots.tsv](pilots.tsv) gives stage, move, slots, profile and scale.
  [pilot.tsv](pilot.tsv) gives stage, move, proof and disproof numbers,
  expansions, used slots, reuse, probes, known probes, visited states,
  prescribed choices and microseconds.
- [finish.tsv](finish.tsv) gives stage, move, guide steps, plan entries,
  marked boards, choices and microseconds. [timings.tsv](timings.tsv)
  records stage and move followed by the pilot and completion timing
  triples. Their elapsed times sum to 51.25 and 607.33 seconds across
  the nine jobs. They overlap in wall time.
- [small.sign](small.sign) and [early.sign](early.sign) record the 21
  small proofs and six earlier checks including two large alternatives.
  Each record gives history, side-to-move result, unfolded visits, states,
  Black decisions and longest path in plies.
- [stages.tsv](stages.tsv) gives the timing triples for the two merges
  and both full replays. Replay times include the two positive checks.
