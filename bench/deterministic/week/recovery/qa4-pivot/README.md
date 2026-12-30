# A two-board route to 2.Qa4 via 2...d5

**Update.** [The rook capture wins after 3.Qxa7](rook/). Only [5.g4 on the c6 board](../qa4-c6/) remains in this strategy. The two-board counts below describe the earlier experiment.

**2.Qa4 is open.** After 1.c4 Nc6 2.Qa4 d5, White has three legal
captures. A Black strategy can bring all three to just two positions
at move five. In each one **only 5.g4 remains open**. Each position
also has an alternative route through 3.cxd5 Qxd5.

| First route | Second route | Black wins checked at move five | Open |
|---|---|---:|---|
| 3.Qxc6 bxc6 4.cxd5 Qxd5 | 3.cxd5 Qxd5 4.Qxc6 bxc6 | 18/19 | 5.g4 |
| 3.Qxa7 Nxa7 4.cxd5 Qxd5 | 3.cxd5 Qxd5 4.Qxa7 Nxa7 | 18/19 | 5.g4 |
| 3.Qxa7 Rxa7 4.cxd5 Qxd5 | 3.cxd5 Qxd5 4.Qxa7 Rxa7 | 18/19 | 5.d4 |

Take the first row plus either of the other two rows. Each pair
leaves four histories on two boards. The [three candidates](candidates)
are ordered as in the table. All four histories are required even
when two have identical FENs.

The [earlier 2...b5 study](../queenside/) had eight outstanding
histories under its QBN plan. These openings and proof depths differ.
Fewer obligations here do not imply a proportional reduction in work.

## Where to concentrate

After 5.g4, Black has four legal captures. One offers a particularly
narrow route. **5...Qxa2 6.Rxa2 Bxg4 7.Rxa7** forces all three
intervening moves. Black can then play only **7...Bxe2** or
**7...Rxa7**. The boards at this point differ only in one black pawn,
on c6 after Qxc6 or b7 after Qxa7. These are separate proof obligations.

A 49.5 million slot CPU search per 5.g4 position left both lines open.
No reply after 7.Rxa7 was established as winning here. With the same
profile, 5.g3 in row one yielded a 1,530-node Black proof beginning
5...Qxa2 after 237,793 expansions. The fallback row with Rxa7
leaves 5.d4 even after the same budget.

## Screening other defenses

Cold probes also yielded 14 independent White wins.

* Of 22 replies to 2.Qa4, White wins against Nd4, a5, b6, d6, e5,
  e6 and h5.
* Of 22 replies to 2...b5 3.Qxb5, White wins against Nb8, a5, a6,
  e5, e6, f5 and Rb8.

The other moves are unclassified by this screen. No unresolved score
or exhausted search was used as a certificate.

## Reproduce

On Linux with the [week build dependencies](../nd4/advance/bxa6/),
Bash and zstd, run from the repository root

```bash
week=bench/deterministic/week
d=$week/recovery/qa4-pivot
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/replay"
bash "$week/alternatives/d5/build.sh" "$t/bin/jobs" "$t/shared"
bash "$d/regenerate.sh" "$t/shared/split" "$t/new"
```

Replay checks each seed with both rule implementations. It reconstructs
the second history of every Black tree and repeats both checks.
The 54 Black seeds become 108 verified full histories, 94,804 nodes.
The 14 White trees have 15,842 nodes. The legal move audit requires
every White choice and exactly one legal Black choice at every internal
node in each partial strategy. The replay directory contains
`a4a7c6a7.gaps` for the knight line, `a4a7a8a7.gaps` for the rook
line, `forced` for 7.Rxa7 and `options7` for the subsequent captures.

Regeneration repeats 19 selected CPU jobs and compares the 68 archived
trees byte for byte. [Measurements](split.tsv) cover 99 independent
searches on a shared GB10 CPU, with up to two processes at once.
They include 44 initial depth-seven probes, a counterexample pass
over those choices, three deeper searches on the move-five boards
and two profiles for each of four difficult moves. They sum to
440,800,976 expansions and 117.185 process-seconds of reported search
time. This excludes replay, composition and repeat testing.

## Adding completed Black wins

Supply tab-separated full history and JSON proof, one row for each
solved key in [candidates](candidates). Either g4 key can instead
be extended by `d5a2a1a2c8g4a2a7` to supply a 7.Rxa7 proof. Subsets
are accepted. Use a new directory each time.

```bash
bash "$d/assemble.sh" "$t/bin" additional.tsv "$t/join"
```

The script transfers each tree to its paired history, verifies both,
and attempts to compose every ancestor. A checked root proof would
appear in `qa4.tsv`. An empty input leaves the root open.

## Continue on four workers

[The seed](seed.sh) replays the evidence and starts each private book with the 108 checked Black rows. Ranks 0 and 1 start from 7.Rxa7 on the c6 board with different proposed replies, Rxa7 and Bxe2. Rank 2 starts with Rxa7 on the b7 board. Rank 3 searches the alternative 5.d4 route. The supervisor may revise the proposals. Pass the service path as `owner` and a Unix timestamp as `end`.

```bash
bash "$d/seed.sh" "$t/bin" "$t/queen" "$rank"
ROTATE_EPOCH=queen1 SHARED_BOOK=1 TRACK_FILE="$t/queen/tracks" \
  SLICE_SECONDS=23 STEPS=11 RECOVER=1 MIN_FREE_KB=183000000 MIN_RAM_KB=48500000 \
  bash "$week/alternatives/supervise.sh" "$t/bin" "$owner" "$t/queen" "$rank" "$end"
```

Retain one verified Black result per candidate. Two ranks can return the same key. Replay each under both move orders using the assembler before counting a closure.
