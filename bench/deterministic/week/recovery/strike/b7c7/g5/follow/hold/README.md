# Why 14...Ng7 cannot win for Black

**[White can avoid defeat four plies earlier](other/)** against 12...g5 and also against 12...Nd6 and 12...Nf6. Both capture orders passed independent replay.

In the [2.Qb3 investigation](../), White can avoid defeat after **14...Ng7**. This rules out the proposed winning strategy through this position. The proof leaves open whether White can force a win. Black has other choices before move 14 and other moves on move 14.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 Nf6 9.Qxe8 Nxe8
10.Rxh7 Rxh7 11.Kg3 Rh4 12.Kxh4 g5 13.Kxg5 Bh6 14.Kxh6 Ng7
```

A [White safety policy](earlier.zst) starts at the [exact history](earlier.key) above. After the compulsory 15.Kxg7 it covers all eight legal Black moves. Independent array and bitboard replay counted **12,612,307 positions, 8,504,908 White decisions, 52,215,114 legal Black moves and 288,032 White terminals**. The count uses the [small-position symmetry rule](../../../../nxh3/kd8/). A repeated position can preserve a safety guarantee. No cycle establishes a win.

## A small reason a promising line failed

The following is a separate defense within that branch. It works after both 19.b3 and 19.b4 when Black chooses the c-pawn capture. In the latter case Black takes en passant. The early policy need not choose this same continuation.

```text
15.Kxg7 a5 16.Kxf7 c5 17.Kxe7 c4 18.a3 a4 19.b3 cxb3
20.Ra2 bxa2 21.d4 axb1=B 22.e4 Bxe4
23.d5 Bxd5 24.Bg2 Bxg2 25.Nh3 Bxh3 26.Ke6 Bxe6
```

On move 21, Black must capture the knight on b1 and promote. All five promotion choices are legal. White wins against the king, knight, queen and rook promotions. The bishop line allows White to offer four more pieces. All the Black replies shown after promotion are compulsory.

| Black promotion | White result shown | Verified positions |
|---|---|---:|
| King | Win | 13 |
| Knight | Win | 9,604 |
| Queen | Win | 24 |
| Rook | Win | 9,721 |
| Bishop, after 22.e4 Bxe4 | Safe | 132 |

After 26...Bxe6 the white bishop on c1 and the black bishop on e6 stay on opposite colors. The white pawn on a3 and the black pawn on a4 block each other. Each pawn occupies its own bishop's color. Neither bishop can capture the opposing pawn, and neither pawn can capture the opposing bishop. Each bishop always has a move. The [132-byte policy](gap2white.policy) includes every Black reply in the ending.

## Replay

From the repository root on Linux with Bash, C++23 and zstd, use the [pilot tools](../../../../ten-g3/pilot/). The replay requires no GPU, Rust build or external tables.

```bash
w=bench/deterministic/week
p=$w/recovery/strike/b7c7/g5/follow/hold
t=$(mktemp -d)
mkdir "$t/bin"
bash "$w/shortcut/build.sh" "$t/bin/jobs"
bash "$w/recovery/pawn/nh4/build.sh" "$t/bin" "$t/bin/white"
bash "$p/replay.sh" "$t/bin" "$t/out"
```

Both rule implementations regenerate the legal deviations along the short line. Each of the four finite win certificates is checked under both pawn histories. Both checkers replay the safety policies under their own prefixes. The larger one was also checked on a second machine.

## Generation

With the antichess `WDL` directories and a current Rust toolchain, the following reproduces the earlier policy. Search proposals depend on table availability. The [seed archive](seeds.zst) preserves the first stage for comparison.

```bash
q=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$q/build.sh" "$t/engine"
bash "$q/build-policy.sh" "$t/policy"
k=$(cat "$p/earlier.key")
PILOT_PRUNE=6 "$t/engine/policy-seed" "$k" 4 22000000 14 0 >"$t/paths"
zstd -qdc "$p/seeds.zst" |cmp - "$t/paths"
"$t/policy/propose" "$k" "$t/paths" 27000000 8 /dev/null >"$t/rebuilt"
zstd -qdc "$p/earlier.zst" |cmp - "$t/rebuilt"
```

[Proposal](earlier.proposal) took 2.11 seconds, [completion](earlier.time) 145.57 seconds, [bitboard replay](f113.bits.time) 33.96 seconds and [array replay](f113.mail.time) 32.51 seconds on a shared GB10. The [smaller runs](times.tsv) list promotion, elapsed seconds and peak KiB for each of proposal, completion, array replay and bitboard replay, then wall seconds through verification. These tests report successful subproblems only.

## Timing the move order change

The [16...c5 sample](test-stats) has 1,426,507 states. We ran the same safety generator and two checkers on Linux GB10 worker A, pinning each to CPU 17 with concurrent searches still active. The order was original, revised, revised, original. All four runs produced byte-identical policies and both checkers reproduced the same statistics.

| Mean elapsed seconds | Original | Revised |
|---|---:|---:|
| Policy generation | 9.475 | 9.325 |
| Bitboard replay | 2.325 | 2.015 |
| Array replay | 2.890 | 2.665 |
| Sum of three stages | 14.690 | 14.005 |

In the [four trials](timings.tsv), mean bitboard verification time decreased 13.3% and the sum decreased 4.7%. The revised code removes string comparisons and the temporary move vector from bitboard replay. The generator also uses numeric move ordering. The array checker retains its independent string comparison. Both checkers disable synchronized stream I/O. The small sample and shared hardware leave uncertainty, especially in generation time. The stages run sequentially in this test, unlike the parallel safety driver. No opening speedup is inferred.

To repeat with the same local tables, check out `9366aa8` in a separate worktree, use its `build-policy.sh` to build the old tools and the current one for the new tools. Pass the two output directories and a fresh results path.

```bash
CORE=17 nice -n12 bash "$p/time.sh" "$t/before" "$t/after" "$t/comparison"
```

The seed and policy samples are included. All policy bytes must match the sample. The TSV records elapsed seconds, user and system CPU seconds and maximum resident memory in KiB.
