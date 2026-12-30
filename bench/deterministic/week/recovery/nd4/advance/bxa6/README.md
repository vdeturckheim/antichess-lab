# Avoiding both 10.bxa6 positions in the 2.d4 plan

[A follow-up](next/) excludes 9...f6 as a forced Black win with two White non-loss certificates and measures the remaining alternatives.

**2.d4 is open.** Taking the bishop with a knight on e7 lets Black
reuse an existing strategy. This bypasses both earlier 10.bxa6 boards.
It does not give a verdict for either bypassed position.

| Strategy | Outstanding histories | Different boards | Full FENs |
|---|---:|---:|---:|
| [Earlier bishop capture](../) | 13 | 7 | 9 |
| Knight capture | 17 | 5 | 7 |

The [queue](queue) contains one example per board. Its five items are
4.Bxg5 and the four moves **10.Nf3, 10.Na3, 10.g3 and 10.f3**. Each
tenth move occurs under four histories. The knight moves have two
different halfmove clocks. Deduplication is for scheduling only.
Every reused strategy needs a full replay under each history.

## Why this works

From **1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Qxa7 Rxa7 5.Bxg5 Rxa2**,
Black can steer both White captures into one position.

```text
6.Bxe7 Nxe7 7.Rxa2 b5 8.cxb5
6.Rxa2 b5 7.Bxe7 Nxe7 8.cxb5

2bqkb1r/2ppnp1p/8/1P6/8/8/RP2PPPP/1N2KBNR b - - 0 8
```

**8...Ba6 is necessary for any Black non-loss here.** All 17 other
legal moves have verified [White wins](eight.zst) under both
histories, 15,605 replay nodes per history. Whether 8...Ba6 suffices
is open.

* **9.Rxa6** loses to 9...f6. A fresh CPU run expanded 354 nodes
  and produced a [31-node proof](rxa6.tsv) identical to a transfer
  from the earlier 7.cxb5 Ba6 8.Bxe7 Nxe7 line.
* **9.bxa6** allows 9...Qa8, reaching the four established research
  targets. Of 20 legal Black moves here, 16 have [White wins](nine.zst),
  34,162 replay nodes under each of three histories. The four unrefuted
  moves in this archive are Qa8, f6, Bh6 and Rg8.

The fourth history reaching the same position after 9...Qa8 plays
7.cxb5 Ba6 8.bxa6 Qa8 9.Bxe7 Nxe7. The alternatives on move nine
above therefore apply to only three histories.

## Independent replay

From a Linux checkout with Bash, zstd and the week dependencies, run

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/bxa6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/replay"
bash "$d/test.sh" "$t/bin" "$t/replay"
bash "$d/alternatives.sh" "$t/bin" "$t/check"
```

The first replay checks all 78 finite Black wins, 3,635 replay nodes
including duplicates. It reconstructs the strategy starting at 2.d4
and requires the exact list of 17 outstanding histories. A separate
[audit](audit.sh) regenerates legal moves to require every White
response and one Black choice at each internal position. The negative
tests remove a legal response and duplicate a leaf. The last command
checks 82 White wins over all applicable histories. All proof rows
must pass both the array and bitboard checkers.

Additional Black wins at keys from `$t/replay/open` can be passed as
plain proof TSVs after the output directory argument of `replay.sh`.
Use a new directory each time. A complete verdict would still need
both independent checks.

## Repeating the CPU experiment

```bash
bash "$week/alternatives/d5/build.sh" "$t/bin/jobs" "$t/shared"
bash "$d/regenerate.sh" "$t/shared/split" "$t/fresh"
```

The script regenerates the 31-node witness and both White archives,
then compares the rows byte for byte. The [raw measurements](split.tsv)
record fresh DFPN searches on a shared GB10 CPU, at most two processes
concurrently. Wall time in seconds and maximum resident KiB are per
process. The r1 and b1 groups tested all 20 replies after each earlier
10.bxa6. The r2 and b2 groups explored 10...Qh4 further. Neither line
closed. The nc1 trial produced the new rook proof. The w8, q1a and
q2a trials produced the White trees. An additional [pilot](pilot.tsv)
attempt after 9.bxa6 f6 used three-piece exits and six-piece pruning.
It found no complete strategy. Scores and unverified exits are never
counted as outcomes.
