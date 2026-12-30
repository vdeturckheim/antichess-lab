# The choice on h3 and an eight-man memory experiment

This continues the [10.Na3 line](../kc3/README.md). The question is
whether White can force a win after 12.Nxb5. The opening remains open.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 b5 12.Nxb5 h6 13.Rxh6 Rxh6 14.Kb4 cxb4
15.c5 Rh3 16.gxh3 d5 17.cxd6 e.p. exd6 18.Nxd6 Bxd6
```

White has 12 moves here. Nine lose to **19...Bxh3**. The tempting
**19.f4** also cannot force a White win. Black can answer
**19...Bxf4 20.exf4 Bxh3**. The recapture on f4 is forced and now
White must take on h3. These two captures have very different evidence.

* **21.Bxh3 loses**. Black has the forcing sequence 21...f5 22.Bxf5 g6
  23.Bxg6 Nh6 24.Bxe8 Nf7 25.Bxf7 b3 26.Bxb3, giving away the last
  black pawn.
* **21.Nxh3** reaches `4k1n1/5pp1/8/8/1p3P2/7N/8/5B2 b - - 0 21`.
  A Black safety policy checks 9,545,302 states, including 25,617,804
  White replies. It prevents a White win, including in cyclic play.
  This alone gives no winning strategy for Black.

The two other White choices, **19.e4** and **19.h4**, remain unclassified.
The 19th-move conclusions here refer to the exact history above.

## The earlier branching points

On a separate White strategy, choose 13.Rxh6, 14.Kb4, 15.c5 and
16.gxh3 where applicable. After ...d5 or ...d6 choose 17.cxd6, taking
en passant when necessary. Black may capture on h3 at moves 17, 19 or
20. White answers with the knight. All six histories reach the same
eight-man position. Black can avoid defeat at that board in each
history because the policy covers every legal White move without
relying on a repetition count or the quiet clock.

| Black decision | White wins checked | Other replies |
|---|---:|---|
| 12.Nxb5 | 13 of 15 | ...h6 and ...d5 |
| 13.Rxh6 | 2 of 3 | ...Rxh6 |
| 15.c5 | 26 of 27 | ...Rh3 |
| 16.gxh3 | 12 of 14 | ...d5 and ...d6 |
| 18.Nxd6 after ...exd6 | 1 of 2 on each move order | ...Bxd6 |

These 55 White wins total 1,236 replay nodes. The table describes a
selected route with 12...d5 set aside. Black safety at the eight-man
board does not propagate up through untested White alternatives.

## Replay without external tables

Use the week binaries [as in the prior experiment](../kc3/README.md).
Build the policy verifiers via the [pilot](../../../../recovery/strike/ten-g3/pilot/README.md)
or compile the two native checkers alone from the repository root.

```sh
week=$PWD/bench/deterministic/week
here=$week/alternatives/bc6/joint/safety
mkdir safety-check
for tool in bits mail; do
  g++ -O3 -std=c++23 -I. -Ibench/hard-search \
    "$week/recovery/strike/nxh3/kd8/$tool.cpp" -o "safety-check/$tool"
done
bash "$here/replay.sh" "$WEEK_BIN" safety-check fresh-safety
```

The script expands the selected White strategy on the full histories,
checks all Black reply lists, and runs both tree checkers on every
short win. It follows the principal history to 21.Nxh3 with both
policy checkers. Both generate the entire reachable graph using one
Black choice and all legal White replies, admitting cycles for safety.
The two terminal and graph-count reports must match the frozen output.
No WDL file, search score or proposal is used as proof. The safety
policy cannot be inserted as a decisive leaf in a win DAG.

## Optional lower-memory proposal experiment

The standard generator records an occupancy mask, piece codes and
search metadata in a hash map. `flat.inc` uses linear probing with
full key comparisons in 16-byte slots. The queue also takes 16 bytes
per board by packing the actual square mask, piece types, side and
en passant state. The literal orientation matters for the move indices.
The generator retains the standard small-board symmetry rules.

This opt-in implementation accepts at most eight men at the root
and preallocates the next power of two above or equal to 1.25 times
the state budget. Large speculative budgets may waste memory.
The checkers are unchanged.

For a matched run, build the standard policy tools and the optional
variant. Supply the local WDL directory matching `tables.sha256`.
Only the required table hashes are included. The data files are
available separately from the [Lichess table archive](https://tablebase.lichess.ovh/tables/antichess/).

```sh
bash "$week/recovery/strike/ten-g3/pilot/build-policy.sh" normal
bash "$here/build.sh" normal packed
WDL=/path/to/tables bash "$here/compare.sh" normal packed fresh-compare
```

`black-seed.zst` contains frozen move proposals from the pilot seed
generator, using Black as side, sign +1, four-piece exits, 17,800,000
slots, profile 14 and scale 6. The original 7,100,000-state run
stopped after 4,613,315 choice bytes. Both generators rebuild that
same prefix from the checked stream and complete the policy using
a common 10,900,000-state cap and center weight 8. Each output must
match the checked policy byte for byte. The timings measure proposal
generation from that checkpoint, excluding seed search and verification.

### Measured checkpoint results

On one shared ARM64 GB10 machine, using g++ 13.3.0 with `-O3` and one
low-priority CPU thread, the [four runs](times.tsv) gave identical
6,289,211-byte policies. The standard memory peak was 586,240 KiB in
both trials. The packed version averaged 316,160 KiB, **46.1% less**.
Mean generation time went from 41.865 s to 30.005 s, **28.3% less**.
The separate complete replay script took 32.95 s and peaked at
707,328 KiB. The reduced memory figure only applies to generation.

The method order was standard, packed, packed, standard. Other workloads
and file-cache warmth were uncontrolled. This is a small checkpoint
benchmark on a single position. It does not measure opening proof speed,
compare devices, or establish the result of the opening.
