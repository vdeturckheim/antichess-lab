# Screening the 12 previously open replies to 19.g5

Starting from the [first tally](../tally.sh), four GB10 GPUs tested all 173 White moves across those 12 positions. The first pass targeted White. Every one of the 111 returned trees instead gave a checked Black win. This rules out individual White choices. It leaves at least one uncertainty under each Black reply.

| Pass | Histories | Slots per history | Policy | Reported expansions | Black wins | White wins | Unresolved |
|---|---:|---:|---|---:|---:|---:|---:|
| First | 173 | 10,400,000 | counter128 | 76,862,911 | 111 | 0 | 62 |
| Retry | 62 | 40,500,000 | negamax128 | 250,764,706 | 0 | 0 | 62 |

We kept the first measurements. A second run of retry rank 0 also gave zero verdicts. Its expansion count was 63,828,046 versus 63,828,036 originally. Exact GPU work counters can vary. The later [rook](../two-rooks/) and [pawn](../h-pawn/) strategies resolved four of the parent positions using a different search.

## Reproduce

With the [parent build](../#check-the-count-without-a-gpu-or-tables), run the first command for CPU-only verification. It regenerates legal children, checks both assignments including the retry, and runs both native tree checkers. The final two commands repeat discovery using a live service on each worker, setting `rank` to 0, 1, 2 or 3.

```sh
bash "$d/coverage/replay.sh" "$t/bin" "$t/screen"
bash "$d/coverage/probe.sh" "$t/bin" "$owner" "$t/probe" "$rank"
bash "$d/coverage/retry.sh" "$t/bin" "$owner" "$t/screen/left" "$t/retry" "$rank"
```
