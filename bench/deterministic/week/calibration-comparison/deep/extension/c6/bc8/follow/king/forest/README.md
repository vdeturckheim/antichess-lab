# The same pawn move saves nine positions

After **either** 25...Kb7 **or** 25...Kb8, follow the [sacrifices](../) through 30.Rxg1. If Black moves the king and White plays 31.Rg6 hxg6, **32.h5 is the only non-losing White move** in every resulting position. The conclusion is conditional on playing this line. It leaves both 30...h5 and 30...h6 open and gives no win or draw verdict at move 25.

```text
25.Bxf8 Kb7 or Kb8   26.Nf4 exf4     27.g3 fxg3
28.Bc5 gxh2          29.Bg1 hxg1=*   30.Rxg1 K~   31.Rg6 hxg6

8  k k k . . . . .
7  k k k . . . . .
6  k k k . P . p .
5  . . . . . . . .
4  . . . . . . . P
3  . . . . . . . .
2  P . . K . . . .
1  . . . . . . . .
   a b c d e f g h   White to move
```

Each `k` marks a possible location of the single Black king. There are eight legal king moves from b7 and five from b8. Four squares overlap. Across all five promotions at move 29 the checkers start from 65 full histories, representing nine distinct positions.

The losing moves share a tactic. Black plays ...g5 and forces hxg5, leaving a lone Black king. For example, with Black on c7 or c8, **32.e7 g5 33.hxg5 Kd8** forces White to capture the last Black piece with 34.exd8 and promote. All five promotions lose. The same approach takes more work from the a-file because Black cannot offer the king on d8 immediately.

| Black king | White moves proved losing | Longest continuation in these proofs |
|---|---:|---:|
| a6, a7 or a8 | 11 each | 38 plies |
| b6, b7, b8 or c6 | 11 each | 6 plies |
| c7 or c8 | 11 each | 4 plies |

The bounds describe these certificates. Shortest play has not been established. [black.tsv](black.tsv) lists each location, proof count, states summed over the eleven proofs, Black decisions summed over them and longest continuation. The [99 finite proofs](wins.zst) are replayed against all 715 corresponding histories by the existing array and bitboard verifiers.

## One safety policy for many roots

The [policy](white.zst) protects White against every Black reply. Instead of solving one graph per root, the proposer inserts all nine positions into one breadth-first queue. A board already reached from another root can reuse its selected response. This is useful where the same promotion or king manoeuvre appears after different pawn races.

[build.sh](build.sh) changes the starting queue in each safety checker to accept multiple full histories. Each still generates all opponent moves and rejects any terminal where White loses. The two move generators and the two board encodings are independent. Both report **3,469,765 states**, **2,314,535 White choices**, and **9,812,010 Black moves**. Recurrent safe positions are allowed. The finite-win verifiers are unchanged.

| Measurement | Single a6 root | All nine roots |
|---|---:|---:|
| Reachable states | 2,007,518 | 3,469,765 |
| Policy construction | 25.70 s | 27.99 s |
| Mailbox verification | 3.84 s | 6.81 s |
| Bitboard verification | 4.33 s | 5.74 s |

All nine roots took 1.73 times the states of the single a6 witness. These are single observations on a shared GB10 CPU, with different machine loads. They exclude seed searches and do not measure a nine-serial-job speedup. [times.tsv](times.tsv) records seconds and peak KiB for construction, each checker in table order, then the separate batch of 99 Black subsearches after ...g5 hxg5 including their local checks.

## Replay and reproduction

From the checkout root on Linux, the following replay runs without table files or a GPU.

```bash
week=bench/deterministic/week
pilot=$week/recovery/strike/ten-g3/pilot
d=$week/calibration-comparison/deep/extension/c6/bc8/follow/king/forest
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/week"
bash "$pilot/build.sh" "$t/pilot"
bash "$d/build.sh" "$t/forest"
bash "$d/replay.sh" "$t/week" "$t/pilot/black" "$t/forest" "$t/check"
```

For optional regeneration, set `WDL` to local table directories as in the [single-position experiment](../). The programme independently replays the results after comparing both streams. Different table coverage may change the proposals.

```bash
bash "$pilot/build-policy.sh" "$t/policy"
bash "$d/regenerate.sh" "$t/week" "$t/pilot" "$t/policy" "$t/rebuilt"
```

## Remaining draw question

A separate attempt at a Black non-loss policy after 30...Ka6 31.Rg6 hxg6 32.h5 gxh5 reached the 22.5 million state cap after 354.81 s and 2,274,944 KiB peak memory. At 17.25 million processed boards there were still 5,148,228 in the queue. No exact draw is claimed.
