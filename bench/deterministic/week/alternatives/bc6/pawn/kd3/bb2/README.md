# After 22...Bb2 the unresolved promotions meet

The [9.Kd3 study](../) reached a single board after 20.a7 Rh3 21.gxh3 Nf6 22.f3 or the two pawn moves in the opposite order. We chose the first history, then **22...Bb2**. [Full history](root) starts at the initial antichess position.

| Position after the chosen Black moves | White replies proved to lose | Open White replies |
|---|---:|---|
| 22...Bb2 | 11 of 14 | 23.a8=B, 23.Be2, 23.Bg2 |
| 23.Be2 Ne4 24.fxe4 Be5 | 15 of 16 | 25.a8=B |
| 23.Bg2 Ne4 24.fxe4 Be5 | 10 of 11 | 25.a8=B |
| 23.a8=B Ne4 24.fxe4 Be5 | 3 of 12 | Nine bishop moves |

23.a8=B Ne4 also permits **24.Bxe4**. The two gaps at 25.a8=B reach the same boards as 23.a8=B Ne4 24.fxe4 Be5 25.Be2 and 25.Bg2 respectively. The clocks and incoming histories differ. A new candidate on either shared board needs replay under both histories. Joining the 39 verified Black wins leaves [ten distinct positions](promotions.tsv), including 24.Bxe4. The [three immediate replies](open.tsv), 22...Bb2 and 9.Kd3 are all unresolved.

## Verify without tablebases

Run from the checkout with the [parent prerequisites](../README.md).

```bash
d=bench/deterministic/week/alternatives/bc6/pawn/kd3
t=$(mktemp -d)
bash "$d/replay.sh" "$t/checked"
bash "$d/bb2/replay.sh" "$t/checked" "$t/bb2"
```

The first strategy follows the [22.Ba6 donor](donor). Its branch 22.Ba6 Bb2 23.f3 supplies Black's decisions for 22.f3 Bb2 23.Ba6. This requires 2,147,460 states at the new history. The other 38 strategies are stored in [other.zst](other.zst) with the same format as the parent. Both the array and bitboard engines check all 39 results at their actual prefixes. Here the positive sign means a win for Black to move. [Verifier output](sign.tsv) gives key, sign, unfolded size, states, decisions and maximum remaining plies. The two runs took 3.90 s and 8.14 s with peak memory of 428,736 and 594,944 KiB. Joining the 11 immediate results visits 2,246,966 states. Joining all 39 visits 2,267,007, counting each shared board once.

## Repeat the search screens

With the pilot build and antichess WDL tables used by the [parent study](../README.md), run `WDL=... bash "$d/bb2/discover.sh" "$t/bin" "$t/screens"`. Each pilot result is a proposed policy requiring separate completion and verification. The script repeats the 29 screens. For the completed strategies use the offline replay above.

[Search measurements](search.tsv) list group, row, key, table exit size, slots, profile, scale, extraction height, proof and disproof numbers, expanded, allocated and reused nodes, table probes and known labels, retained and deferred subtrees, wall seconds, peak KiB and exit status. [Stage measurements](timing.tsv) record individual finishes and checks. The `nkf` series is for immediate replies, the `g25` and `qg25` series for deeper replies. Times were collected during concurrent work on one GB10. Table coverage can change the discovery path. No heuristic or table hit is accepted as an outcome.
