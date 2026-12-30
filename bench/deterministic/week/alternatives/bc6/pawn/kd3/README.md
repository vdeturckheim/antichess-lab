# Two White pawn moves meet at the same board

This study starts after [8...c5](../). White has played **9.Kd3**. We tested a Black strategy under compulsory capture with no royal king, no castling, en passant and five promotions. The result is partial. The legal White options at each selected position are counted independently. The rows overlap and cannot be added to estimate a percentage of the opening.

| Black's selected line | White replies with full Black wins | Still open |
|---|---:|---|
| 9...b5 10.cxb5 Ba6 11.bxa6 Qc7 | 21 of 22 | 12.Na3 |
| 12...Qxh2 13.Rxh2 Kd8 14.Rxh7 Rxh7 | 20 of 21 | 15.Kd4 |
| 15...cxd4 16.exd4 Kc7 | 16 of 17 | 17.d5 |
| 17...e5 18.dxe6 e.p. Bxa3 19.exd7 Kxd7 | 10 of 12 | 20.a7 and 20.f3 |
| 20.f3 Nh6 | 8 of 10 | 21.Be2 and 21.g4 |
| 20.a7 Rh3 21.gxh3 Nf6 | 15 of 16 | 22.f3 |
| 20.f3 Rh3 21.gxh3 Nf6 | 8 of 9 | 22.a7 |

Both 21.Nxh3 replies also lose. The [101 independently replayed Black wins](sign.tsv) cover every obligation except **one shared position** on the ...Rh3 route. Joining them visits 4,257,430 states before reporting [the remaining gap](open.tsv).

At the fourth row the original policies were 20.a7 Rh3 and 20.f3 Nh6. We tested **20.f3 Rh3** to share a difficult position. The following lines reach exactly the same board, both with a quiet clock of zero.

* 20.a7 Rh3 21.gxh3 Nf6 22.f3
* 20.f3 Rh3 21.gxh3 Nf6 22.a7

`8/P2k1pp1/5n2/8/8/b4P1P/8/5BN1 b - - 0 22`

Both histories need independent replay. To extend the shared position, try a single candidate after either prefix, then substitute the prefix in a second candidate and replay both. An unavailable table, interrupted guide or time limit leaves an unknown result.

## Replay and extend locally

From a checkout on Linux with Bash, C++23, awk, GNU time and zstd, run the following commands. They work offline. The stream contains a full history on each line beginning with `@`, followed by Black choices in the checkers' DFS order. Each checker reconstructs White replies independently, rejects repetition and draw risk and verifies that a truncated stream fails.

```bash
d=bench/deterministic/week/alternatives/bc6/pawn/kd3
t=$(mktemp -d)
bash "$d/replay.sh" "$t/checked"
bash "$d/connect.sh" "$t/checked" "$t/combined" >"$t/gaps"
cmp "$t/gaps" "$d/open.tsv"
```

The optional last arguments of `connect.sh` are alternating manifest and DAG directory paths. For example, two complete extra inputs can be passed as `a/manifest a b/manifest b`. The trial drops the old ...Nh6 edges, emits the remaining obligations under ...Rh3, and only claims a new parent when both checkers accept that full history. The individual wins are available to reuse from `$t/checked/manifest` and `$t/checked/moves`.

## Recreate the discovery search

[Split](../../../../alternatives/d5/) retains fully discharged siblings from an unfinished DFPN run. Our `frontier.cpp` applies this split to the [table-guided pilot](../../../../recovery/strike/ten-g3/pilot/). At the target turn it follows the selected choice. At the opposing turn it either follows every allocated legal move or reports the whole node as open when some branches are implicit. Solved siblings become candidate paths with the complete history. Reaching a positive table label does not authorize a certificate. The ordinary guide must replace every label with moves and both replay engines must accept the entire result.

To rebuild, start from a pilot build and set `WDL` to absolute local table directories separated by colons. The discovery runs used local research tables, including selected [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/). Different coverage can change discovery or prevent completion. No external tables enter the archived replay.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/bin"
bash "$d/discover.sh" "$t/bin" "$t/run"
export PILOT_SIDE=black PILOT_PRUNE=6
bash "$d/screen.sh" "$t/run/frontier" "$d/shared" "$t/scout" 5 1150000 14 4 2
g++ -O3 -std=c++23 -I. -I"$week" "$d/reopen.cpp" -o "$t/reopen"
# For a completed pass of a Black guide that wrote a complete stream with '?' gaps
# "$t/reopen" "$history" <"$guide/unfinished" >"$t/remaining-keys"
```

The initial scan expanded 163,211,291 nodes across 15 split calls. A second pass over seven positions expanded 23,643,898 nodes. Four candidates survived both checkers, including one with 1,090,661 distinct states. All timings are concurrent-workload observations on one GB10 host and include no speedup claim.

## What made the difference

The 22.Ba6 line is the main example. With six-piece table exits the finishing stage hit a cap of 42,000,000 steps after 325.55 seconds. Its prefix already contained 10,321,082 decisions or deferred markers. The shorter approach played 22...Bb2 23.f3 Ke6. After 24.a8=B the important alternative was **24...Nh7**. The plan after 24.Be2 Kd5 25.Bd1 came from a matching position with 23...Kd6. Both kings have landed on d5 and their earlier squares are immaterial to move generation. We kept four-piece exits for most of the proposal and allowed five on 24.Bf1 Kd5 25.Bg2. The finishing stage used 6,839,561 steps and took 29.69 seconds. The result replayed in both engines with 2,450,020 states, 1,473,915 decisions and a maximum of 162 further plies. Discovery took multiple searches, so these stage times do not measure an end-to-end speedup.

Similarly, after 20.f3 Rh3 21.gxh3 Nf6 22.Be2 a run with five-piece exits reached 23,000,000 guide steps without success. Four-piece exits, preserving the resolved siblings across four partial searches, yielded an accepted proof of 734,216 states.

For 22.Bg2 the guide reached 3,270,725 states but deferred [six positions](repair.keys). Our `reopen.cpp` walks that complete candidate stream to recover the exact opening history of the first occurrence of each unknown position. It accepts a maximum of eleven men at the root and is a diagnostic only. It expects a Black decision stream, including every deferred marker. It cannot consume a budget-truncated prefix. Six small DFPN searches reached four-piece exits. Replaying the saved proposals required another 1,350 guide steps to reach the accepted proof of 3,271,377 states. Both offline engines agree on the result.

```bash
# Optional rediscovery with the same or similar local table coverage
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
zstd -dc "$d/bg2.plan.zst" >"$t/bg2"
k=$(cat "$d/bg2")
"$t/bin/finish-small" "$k" "$t/bg2" 23000000 "$t/attempt" || test $? = 3
if test -s "$t/attempt/unfinished"; then
    bash "$d/repair.sh" "$t/bin" "$k" "$t/bg2" "$t/attempt/unfinished" "$t/fixed" 41000000
fi
```

[Verifier results](sign.tsv) contain full key, sign for the side to move, unfolded tree count, distinct states, decisions and maximum continuation length. The largest replay depth is 170 plies. The array and bitboard passes over all certificates took 13.01 s and 27.67 s respectively.

* [Split logs](split.tsv) list batch, row, key, target, slots, profile, scale, height, proof and disproof numbers, reused, expanded and allocated nodes, retained and deferred subtrees, internal time, wall seconds, peak KiB and exit code.
* [Pilot logs](pilot.tsv) list row, key, proof and disproof numbers, expanded, allocated and reused nodes, WDL probes and known labels, wall seconds, peak KiB and exit code.
* [Selected follow-ups](selected.tsv) and [repair probes](fix.tsv) record batch, row, key, exit threshold, slots, profile, scale, height, then the same pilot fields with retained and deferred counts before wall seconds. Cutoffs and branch exclusions may make a proof number zero. They cannot substitute for the [full history checks](initial-sign.tsv).
* [Stage timings](timing.tsv) include unsuccessful runs. The five-piece 22.Be2 attempt is `ef20m_3`, the four-piece plan is `f20l1`, 22.Bg2 and its recovery are `ef20m_2` and `ef20m_2.retry`. For 22.Ba6 the two finishing runs are `doneba` and `ba6final`.
