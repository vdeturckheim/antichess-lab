# Can White refute 3...Na5?

**Still open.** The [earlier study](../) reduces one candidate White
strategy to two histories that reach the same board. We verified a
White win against seven of the 19 Black replies at that board.
Twelve replies remain unresolved. We also verified 97 Black wins
against specific White choices on move ten. These are reasons to
avoid those choices. The rest of the White plan remains open.

The position comes from either 1.c4 Nc6 2.Qb3 b5 3.Qxb5 or
1.c4 Nc6 2.Qa4 b5 3.Qxb5. Continue with 3...Na5 4.Qxd7 Nxc4
5.Qxd8 Kxd8 6.g4 Bxg4 7.b3, then play either capture order.

```text
7...Bxe2 8.Nxe2 Nxd2 9.Nxd2
7...Nxd2 8.Nxd2 Bxe2 9.Nxe2

r2k1bnr/p1p1pppp/8/8/8/1P6/P2NNP1P/R1B1KB1R b - - 0 9
```

## Reusable move orders

The seven covered moves are **9...a5, Rb8, c5, e5, e6, f5 and Nf6**.
All 276 White replies to the remaining twelve Black moves received
a bounded probe. The best opportunities for sharing a proof appeared
in two groups.

* Against **9...Ke8, Kc8, Kd7 or Rc8**, try 10.Rg1. If Black plays
  10...f6, the continuation 11.Rxg7 Bxg7 12.Nf3 reaches the same
  board as 9...f6 10.Rg1 followed by that king or rook move and
  the same continuation. Replay transfers checked subtrees in all
  four cases. For example, after 9...Kc8 10.Rg1 f6 11.Rxg7 Bxg7
  12.Nf3 Bf8, 13.Ne5 yields a verified 5,997-node White win. The
  line after 12...Bh6 is still open.
* Against **9...c6**, try 10.Rg1 g6 11.Rxg6 fxg6 12.Ng3. The
  initial search selected different White plans after 12...Ke8,
  12...Kd7 and 12...Kc7. Testing 13.Bb5 cxb5 14.Nde4 in all three
  positions instead brought the latter two together after
  14...Kd6 15.Nxd6 exd6. The five remaining histories in this
  9...c6 plan consist of three different 14...Bh6 lines and two
  continuations of the shared 14...Kd6 position.

The [open list](open) is for one queen route and one capture order.
Its 67 entries correspond to 57 distinct FENs. The list depends
on the choices above and the depth of the search.
An open history has no assigned game value.

## Replay and regeneration

From the repository root on Linux with zstd and the week dependencies,
run

```sh
week=bench/deterministic/week
d="$week/recovery/qb3-b5/third/na5"
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
bash "$d/rebuild.sh" "$t/bin"
```

`white.zst` stores 449 White witnesses. `black.zst` separately stores
97 counterexamples. Replay checks both archives against all four
histories using the mailbox and bitboard verifiers. It combines the
White witnesses with the seven parent records from `../trees.zst`
per queen route. A fresh proof database and zero-search repair then
reconstruct the exact open lists from both 3...Na5 positions.

`rebuild.sh` regenerates the two archives from 125 selected CPU jobs
and compares the uncompressed records byte for byte. In
`selected.jobs` the first field distinguishes unchanged White output,
the 14...Kd6 pair, the 9...f6 swaps and the separate Black archive.

The 426 probes in `screen.jobs` ran on one low-priority CPU thread.
Each row lists key, target, slot budget, profile, scale and extraction
depth. Matching rows in `measures.csv` list key, expansions, slots
used, records, deferred histories and seconds. The solver reported
1,304,897,906 expansions in 286.578 seconds, rounded. Work overlaps
across trials. Startup, replay and the two reused probes in
`reused.jobs` and `reused.csv` are excluded.
