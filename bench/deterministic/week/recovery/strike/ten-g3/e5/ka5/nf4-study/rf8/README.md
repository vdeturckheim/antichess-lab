# The last rook move after 23.Kc5

**23...Rf8 24.g6 hxg6 25.Rd2** gives White a winning strategy in this [21...Nf4 line](../). The [two checkers](verify.tsv) agree on 5,445,720 states, 3,453,791 White decisions and a longest continuation of 210 plies.

A single depth-first proof-number search after 24...hxg6 exhausted 110 million slots without producing a strategy. The repeated board after 25...Rd8 26.Rxd8 made it possible to share work across three different rook moves. We divided the missing continuations between workers. A candidate from one history supplied possible choices for the others. Every verdict still required a full replay from the opening.

The [first](search-1.tsv) and [second](search-2.tsv) worker logs cover 46 repair trials with 830,337,611 expansions in total. Each row gives the batch, slot limit, profile, scale, split depth, opening history, proof and disproof numbers, expansions, slots, hits, reuse count, solved fragments and deferred branches. The figures include repeated work. They exclude earlier exploration, work on the other rook branches and completion.

The [donor set](donors.zst) combines those suggestions, paths from the other rook branches and two paths from earlier proofs needed to reproduce the selected move choices. The [final plan](plan.zst) leaves 26 three-piece and 1,106 four-piece continuations. Writing the explicit stream took [83.92 seconds](finish.time) on a Linux GB10 worker. Array and bitboard verification took [7.13](verify.time) and [32.30](verifybits.time) seconds. Each timing file lists seconds and peak resident KiB.

## Verify or regenerate

Use the [parent replay instructions](../) for the full 14-reply test with no table dependencies. To regenerate just the plan using the [native pilot](../../../../pilot/) and the [rook tool](../rooks/), run from the repository root.

```sh
week=bench/deterministic/week
q=$week/recovery/strike/ten-g3/e5/ka5/nf4-study
t=$(mktemp -d)
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$q/rooks/build-derive.sh" "$t/pilot" "$t/derive"
bash "$q/rf8/derive.sh" "$t/derive" "$t/rebuilt"
```

With compatible antichess tables in `WDL`, continue from this proposal. The resulting explicit strategy can change with the local tables. Only a complete independently replayed stream establishes the result.

```sh
bash "$q/../knight-ends/deepen.sh" "$t/pilot" "$t/rebuilt/stage" "$t/new"
```
