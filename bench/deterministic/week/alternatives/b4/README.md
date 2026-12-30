# 1.c4 Nc6 2.b4 Nxb4 3.Qc2

**Black must play 3...Nxa2 to have any chance of avoiding a loss in this
line.** After the only other capture, 3...Nxc2, White wins with 4.Kd1.
Both independent replay engines accept the 56-node strategy.

The [earlier campaign](../../../../c4root/) recorded 289 nodes for
3...Nxc2 and an inconclusive 950-million-slot search at 3...Nxa2.
We regenerated the win using native CPU search. The new tree is smaller.
No claim of minimality follows. Neither player has a complete strategy
in this package after 3...Nxa2.

## Three choices for White

| White fourth move | Verified results |
|---|---|
| 4.Qxa2 | Black wins. Seven Black replies have proofs. The smallest retained line starts 4...a5 and uses 723 nodes including the choice. |
| 4.Rxa2 | White wins against 11 of the 19 legal replies. |
| 4.Qxh7 | White wins against 4...Nxc1. The other reply forces 4...Rxh7 5.Rxa2 Rxh2. |

After this last exchange, White has two legal captures. After **6.Rxa7**,
the 6...Rxg2 branch has a White win. The other two remain open here.
After **6.Rxh2**, White wins against 12 of 17 legal replies. The five gaps
are **6...a6, b5, c6, f6 and Nh6**. Search limits give no outcome.

## Reducing 6...f6 to one position

After **6.Rxh2 f6 7.Rxa7 Rxa7 8.Nf3**, White has verified strategies for
18 of the 20 Black moves. The remaining two let White reach the same
position in opposite orders. Each line below lists just the continuation
whose certificate is still needed.

```text
8...Ra3 9.Nxa3   (12 of 13 Black replies covered)  9...b5  10.cxb5
8...b5  9.cxb5   (20 of 21 Black replies covered)  9...Ra3 10.Nxa3
                            |
                            + 10...Ba6 11.bxa6  (12 of 13 covered at move 10)
                            + 11...Qa8           (13 of 14 covered at move 11)
```

A White win after **11...Qa8** would complete this plan against 6...f6,
subject to final replay at both histories. It would also answer **4.Rxa2
f6**. After 5.Rxa7 Rxa7 6.Qxh7 Rxh7 7.Nf3 Rxh2 8.Rxh2 all three
Black captures are compulsory and the position matches the one above
after 8.Nf3 apart from the halfmove clock. The 50 verified replies
on moves eight and nine replayed under all five matching move orders.
A Black win after 11...Qa8 would only
refute these particular White choices. We proved Black wins against seven
of White's 25 moves at this point, namely **12.Bb2, e4, Nd4, Ng1, g4,
Rh5 and Rh8**.

A candidate is **12.Ng5**, where 12...Qxa6 has a White win. Both
12...fxg5 and 12...Qxg2 remain open here. Against the latter, 13.Rxg2
loses to 13...fxg5, so any White win requires 13.Bxg2.
On the first line above the key at the gap is

```text
xc2c4b8c6b2b4c6b4d1c2b4a2c2h7h8h7a1a2h7h2h1h2f7f6a2a7a8a7g1f3a7a3b1a3b7b5c4b5c8a6b5a6d8a8
```

## How many other paths share the work?

[The enumerator](crossings.sh) starts just after 3...Nxa2 and tries all
legal orders of the same seven White and six Black moves up to the shared
position after move 10 by White. Every step regenerates legal captures
from the complete history. The **34** successful orders include 17 starting
with 4.Rxa2 b5, six with 4.Rxa2 f6, and 11 with 4.Qxh7 Rxh7.

The board, side and en passant rights agree. The halfmove clock is zero
on 25 paths and one on nine. We transported the 12 checked siblings of
10...Ba6, the 13 checked siblings of 11...Qa8 and the answer to
12...Qxa6. We also replayed the seven Black counters at move 12 and the
defense to 13.Rxg2. All 34 survived full replay on all 34 histories.
This makes 884 White and 272 Black checks including the original rows.
Reuse here demonstrates
a way to avoid searching a continuation repeatedly. Coverage of the
other moves along the 34 approach paths still has to be proved.

## Reproduction

Use Linux, Bash, C++23, SQLite and Zstandard development headers. From
the repository root run

```bash
d=bench/deterministic/week/alternatives/b4
tmp=$(mktemp -d)
bash bench/deterministic/week/build.sh "$tmp/bin"
bash "$d/verify.sh" "$tmp/bin"
bash "$d/regenerate.sh" "$tmp/bin" "$tmp/rebuilt"
```

[The retained trials](trials.tsv) contain batch name, slot cap, profile,
target color (0 White, 1 Black), UCI history prefixed with `x`, sign for
the side to move, proof number, disproof number, expansions, microseconds,
state and suggested move. The scale is 4 throughout. These 307 jobs on
GB10 CPU cores account for 865,464,562 expansions and 117.076 summed
search seconds. Timers cover individual searches, exclude separate
replay and omit other exploratory work. The 170 certificates comprise
101,122 tree nodes. The 137 remaining trials have no certificate, including
some later solved by a different batch.

[Verification](verify.sh) checks legal denominators and the exact gaps
on the f6 route, validates every certificate with `check` and `bits`,
combines the 4.Qxa2 proof and tests all transports. Regeneration starts
with an empty book, compares the signed results and expansion counts,
and checks the uncompressed proof rows byte for byte.

[Future assembly](finish-f6.sh) accepts the binary directory and one
additional TSV file. Supply either a White certificate at the gap above
or the two outstanding 12.Ng5 children using the suffixes `f3g5f6g5`
and `f3g5a8g2`. It attempts to combine the two histories and only prints
a result after both verifiers accept a full win against 6...f6. Add
`--rook` as the third argument to assemble the 4.Rxa2 f6 route.
No successful end-to-end assembly is available yet.
