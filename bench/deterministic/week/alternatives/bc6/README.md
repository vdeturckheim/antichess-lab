# A different queen sacrifice against 1...Nc6

**1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7** gives Black two choices.
White beats **4...Nxc1** with 5.Qxa8. The other choice, **4...Rxa7**,
is unresolved. This is an alternative to the [3.Qc2 investigation](../b4/).
It provides no verdict on 2.b4, 1...Nc6 or 1.c4.

After **4...Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2**, White has 16 moves. Fourteen
leave the knight on b1 for Black's rook to take.

## A test of compulsory captures

After **7...Rxb1**, thirteen of the fourteen choices give White a win
in which Black can only capture for the rest of the game. The exception
is **7.f3**. Two independent exhaustive searches found that **any White
win after 7.f3 Rxb1 must allow at least four Black noncaptures on some
line**. White may still win there.

[Sweep](sweep.cpp) measures the number of Black noncaptures allowed
along each branch. Every Black move either takes a White piece or spends
one unit of that allowance. This gives a finite search with no depth
estimate. At White turns one move suffices. At Black turns the whole
legal list must fit the budget, with a separate copy of the allowance
for each branch. A noncapturing pawn push spends a unit too.

The bounded search disregards draws and prior history after validating
the prefix. This gives White extra chances. A negative answer in that
relaxation excludes every legal White win with that budget. A positive
answer only counts here after full replay with draw checks. The solver
aborts on memory limits, arithmetic overflow or replay failure.
[Defense](defend.cpp) independently tries to spoil White's plan using
bitboards. It detects captures from the change in White occupancy.
Both programs cache full position identities on White turns, including
en passant and remaining allowance.

At allowance three for 7.f3, the [two searches](bound.tsv) stored
17,347,143 positions and 3,709,930 blocked positions respectively. They
order moves differently and the second caches only successful defenses.
For the [zero-allowance sweep](sweep.tsv), we included three earlier
...Nxc1 tests. After 3.Qa4 Nxa2, both 4.Qxa7 and 4.Qxd7 beat ...Nxc1
under this restriction. After 3.Qb3 Nxa2 4.Qxb7 Nxc1 the restricted
search fails. See the [independent results](defense.tsv). In these
files the columns are history, allowance, newly cached positions and
tree nodes for Sweep or a White success flag for Defense.

## Two White plans converge

The counts below are the original baseline. [Both c6 continuations](joint/) and [8...Nh6 against 7.e3](joint/nh6/) now have verified White wins. See the [complete route audit](bridge/) for the two remaining replies after 7.e3 and [the pawn study](pawn/) for 8...c5. [7.d3](d3/) offers a separate plan.

| After 6...Rxb2 | Verified White wins | Black replies still open |
|---|---:|---|
| 7.e3 Rxd2 8.Kxd2 | 12/16 | b5, c5, c6, Nh6 |
| 7.c5 Rxd2 8.Kxd2 | 10/15 | b5, b6, c6, d5, d6 |

Both plans already beat 7...Rxb1. Against **8...c6** the moves **9.c5**
and **9.e3** respectively reach the same full FEN. White wins against
**15 of 17** replies. The remaining two allow **10.Ba6**. The following
moves are choices in a proposed strategy. Every off-line Black response
to these choices through move 11 has a White certificate.

```text
9...Qa5 10.Ba6 Qxc5 11.Bxb7 Bxb7    open
9...Qc7 10.Ba6 Qxh2 11.Rxh2 bxa6    open
```

Each line exhausted a fresh 68.8-million-slot DFPN run. In the first,
**12.Na3** beats **12...Qxa3** in 16 nodes and still needs an answer
to **12...Qxe3**. In the second line **11.Bxb7** loses to
**11...Bxb7**, so 11.Rxh2 is necessary. Then **12.Rh7** forces
**12...Rxh7** and remains open.
Every retained continuation from move nine onward was separately
replayed on both histories. A White solution at both gaps would answer
8...c6 in both plans. Other eighth moves would still remain.

## Reproduction

Use Bash on Linux with C++23 and the [week build](../../build.sh)
dependencies. Run from the repository root.

```bash
d=bench/deterministic/week/alternatives/bc6
tmp=$(mktemp -d)
bash bench/deterministic/week/build.sh "$tmp/bin"
bash "$d/verify.sh" "$tmp/bin"
bash "$d/regenerate.sh" "$tmp/bin" "$tmp/bounds" bounded
bash "$d/regenerate.sh" "$tmp/bin" "$tmp/trees" dfpn
```

The quick verification replays all certificates with two engines,
checks exact legal denominators, reconstructs the Black counters and
tests the transposition. Run the bounded regeneration to recompute
the negative search result. Both regeneration modes compare the
uncompressed strategies byte for byte. [DFPN records](trials.tsv)
contain batch, slots, UCI history, sign for the player to move, proof
and disproof numbers, expansions, microseconds, status and suggested
move. The CPU runs use profile 16, scale 4 and White as target. A zero
sign supplies no result. The 76 listed DFPN trials used 625,978,222
expansions and 84.007 summed search seconds on GB10 CPU cores. These
counts exclude separate replay and earlier exploration.
