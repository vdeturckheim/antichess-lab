# Reusing moves during antichess safety search

A White safety policy rules out a Black win by covering every Black reply, including a possible stalemate or loss of material. It can have cycles. Construction is expensive because Black can often choose freely after White offers a pawn or a rook. These tests are on 1.c4 c6 and continue the [two king replies to 25.Bxf8](../../shared/). The two pawn advances on move 30 are separate obligations from the [already checked king moves](../../king/forest/).

## Avoiding work when a reached position dominates

[fast.sh](fast.sh) builds the unchanged [indexed queue](../../../../../../../../alternatives/bc6/joint/safety/queue/) and an opt-in variant with the same compiler settings. The ordinary proposer scores every White move, including a count of Black replies that return to the reached graph. In [reached.inc](reached.inc) we first check the exact board keys of the immediate successors. With the existing scores, at most 512 replies and a center weight in 0 through 32, every admissible already reached successor scores at least 89,312. An unreached successor scores at most 64,400. Scanning only reached successors therefore gives the same move when any exists. Ties retain the first move in UCI order. The optimization skips the more expensive scan of two-ply continuations in this case. Unusual weights use the original ordering.

## Sharing a partial proposal

[hint.inc](hint.inc) also accepts a donor origin via `HINT_KEY` and a binary prefix via `HINT_MOVES`. It reconstructs the donor queue from the original history, stopping at the last complete move byte. The dictionary for the new run matches the literal orientation, pieces, turn and en passant marker. A reflected position could change an index in the sorted legal moves. Both searches must use the same owner, UCI ordering and four-piece orbit convention. Existing checkpoint and seed choices take precedence.

A hint is only a candidate. Donors can change a proposal, potentially for the worse. Either a missing reply or a losing terminal invalidates a safety certificate. The final mailbox and bitboard checkers receive only the full history and proposed move stream. They require no table files, donor or seed.

## Reproduction

Run from the checkout root on Linux with GCC, GNU time, zstd and Rust. Provide a colon-separated `WDL` path with the relevant [antichess table files](https://tablebase.lichess.ovh/tables/antichess/). Coverage can affect move selection. Only seeds and measurements are included here.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/bc8/follow/pawns/scout
t=$(mktemp -d)
export WDL_PIECES=6
bash "$week/recovery/strike/ten-g3/pilot/build-policy.sh" "$t/policy"
bash "$d/fast.sh" "$t/policy" "$t/bin"
zstd -dc "$d/2.zst" >"$t/seed"
bash "$d/compare.sh" "$t/bin" "$(sed -n 2p "$d/roots")" "$t/seed" "$t/paired"
bash "$d/paired.sh" "$t/bin" "$t/cross"
bash "$d/finished.sh" "$t/bin" "$t/policy" "$t/complete"
```

The first three lines of [roots](roots) are the 25...Kb7 and 30...h6, 25...Kb7 and 30...h5, and 25...Kb8 and 30...h6 histories. The compressed seeds contain candidate White routes from each of these positions. [finished.sh](finished.sh) instead reuses the smaller checked position at 31...hxg6 from [the earlier king experiment](../../king/). All measured processes run sequentially on one CPU thread per trial. Times reflect contention on a shared GB10 machine.

## Measured effects

The [completed control](finished.tsv) reproduced **the same White safety witness** for all 2,007,518 states. Both replays agreed on 1,338,355 choices, 6,166,023 Black moves and 2,780 terminals. The fast path handled 671,972 choices directly. Both proposers used 870,375 table probes. The totals below include independent replay, with a common seed and already built executables. This is one control, and verification timings vary.

| Method | Construct (s) | Mailbox (s) | Bitboard (s) | Total (s) |
|---|---:|---:|---:|---:|
| Indexed queue | 20.34 | 4.56 | 3.13 | 28.03 |
| Immediate successors first | 12.23 | 4.68 | 2.92 | 19.83 |

The [ABBA control](abba.tsv) at 30...h5 has a 500,000-state cap. Both A runs combined took 7.38 seconds and both B runs took 5.03 seconds, a 1.47× proposal speedup for this prefix. C reuses the first 50,000 bytes from A on the identical root. At 250,000 processed states it made 131,145 table probes compared with 193,020 for A and B. All five streams matched for 215,551 bytes. The first two TSVs give run, move bytes (or a dash for verification), wall seconds and peak KiB.

The [different-root test](paired.tsv) uses the first 135,000 choices from 25...Kb7 and 30...h6 while exploring 25...Kb8 and 30...h6 with a 395,000-state cap. Its extra column before the move count gives table probes at 250,000 processed states. The donor hit its cap earlier. Reuse reduced probes from 195,425 to 72,241, but decoding and lookups cost time and the two policies differed. The run took 2.15 seconds with the donor and 2.06 seconds without, excluding the donor's 1.39 seconds. The default leaves this option disabled.

Only the completed king-move control is a verified result. Neither capped test establishes a result for either pawn advance.
