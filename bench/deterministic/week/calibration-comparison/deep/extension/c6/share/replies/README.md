# Which knight defenses still work against 10.Ke3?

These are two separate choices by Black on move ten after [9...g5](anchor) 10.Ke3. All counts refer to that exact history and the named continuations.

## 10...Nd5 11.Qxd5

White now has verified wins against **11 of 18** Black replies. The [earlier nine](../../qb3/) are joined by **11...a5** (48,876 nodes) and **11...a6** (15,231 nodes). The former begins 12.bxa5 Rxa5 13.Qxf7. The latter begins 12.Qxg5.

* **11...Rd8 12.Qxg5** has White wins against 16 of 17 replies. Only 12...a5 remains, just as on the Qb3 route. The king is on a different square in the two lines.
* **11...f6 12.Qxg8 Rxg8 13.Kd2** has 17 of 20 in the compact collection. The remaining Black moves here are 13...d6, 13...d5 and 13...Rh8. A separate [graph proof](../f6/) covers all three, raising the combined count after 11.Qxd5 to **12 of 18**.

## 10...Ne6 11.Qxd7 Kxd7

Black can win against **18 of 21** White moves. The three unresolved moves are **12.Kd3**, **12.Kd4** and **12.Kf4**. This is a useful filter for selecting White's strategy.

After **12.Kd3**, White has wins against **22 of 27** replies. The remaining replies all move the e6 knight, to g7, f4, c5, c7 or d8. Moving it to d4 loses. The proof of **12...Nd4** has 47,246 nodes. One line is

> 13.Bxg5 Nxe2 14.Bxe7 Nxg1 15.Rxg1 Kxe7 16.Kd4 Re8 17.Kc5 a6 18.Bxa6 Rc8 19.Bxc8 Kd7 20.Bxd7 Bxc5 21.bxc5

The last two gaps in that strategy, 21...h6 and 21...f5, required 27,845,183 and 10,584,388 expansions respectively. Each was checked before the parent proof was assembled.

## Verification and cost

The [reproduction commands](../) rebuild the [93 selected cold runs](search.tsv) using shared DFPN at scale 4 with table probes disabled. Those runs expanded 322,416,399 nodes on a shared GB10. Their individual wall times sum to 64.01 seconds, and the largest peak RSS was 929,280 KiB. These figures omit exploratory runs, compilation, assembly and verification. Cold replay compares the deterministic counters and all JSON bytes.

The [archive](wins.zst) contains 237 full-history proof records. Eight keys recur across searches. [Offline replay](replay.sh) checks the [first records](sign.tsv) and [repeat records](repeats.tsv) separately with both verifiers. It then combines the unique histories with nine prior proofs and replays all [264 results](checked.tsv). The array and bitboard passes over these results took 0.35 and 0.73 seconds. Removing the proof for 14...Rxa2 after 11...a5 12.bxa5 Rxa5 13.Qxf7 Kxf7 14.Rb1 must reopen 11...a5.

Each [count](counts) gives a parent, the number of replies proven wins for the side to move **after** that reply, and the number of legal replies. The second column therefore counts Black wins at the 11...Kxd7 parent and White wins on all other rows. [Open](open) is the complement in this collection. These are partial results. They decide neither 9...g5 nor 1.c4.
