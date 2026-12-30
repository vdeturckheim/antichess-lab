# When should a repeated prefix trigger a second DFPN pass?

Keep ordinary search first. On **896 held-out Black-to-move positions** at 2.11 million slots, always filtering earlier positions yielded two fewer verified Black wins. A selective second pass did salvage usable replies from otherwise blocked searches. The originally successful [3.Qc2 experiment](../merge/nf3/next/) is excluded here.

| Sample | Slots | Black wins, ordinary → guarded | White wins | Open, ordinary → guarded | Same selected Black moves still open | Their verified replies, ordinary → guarded |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Public | 2.11M | 281 → 281 | 63 | 94 → 94 | 84 | 326 → 326 of 828 |
| Public, deeper subset | 21.1M | 57 → 56 | 15 | 7 → 8 | 5 | 43 → 43 of 62 |
| Rolling snapshot, immediate return possible | 2.11M | 102 → 100 | 0 | 356 → 358 | 324 | 1,917 → 1,945 of 4,847 |
| Rolling, 21 blocked at 2.11M | 21.1M | 0 → 1 | 0 | 21 → 20 | 6 | 45 → 47 of 123 |

Both complete Black wins lost at 2.11M were in the rolling sample, IDs 2775 and 8096. The deeper public comparison lost ID 268 at 21.1M. At 42.2M on that same root, both solved it. Ordinary search used 11,927,665 slots and guarded search used 27,630,958. A changed move order and tree can cost more even when a repetition is impossible in any accepted final proof. These are finite-budget comparisons.

## A narrower use

Use [retry.sh](retry.sh) to run the ordinary split once. If `join --safe` discards any pending history, retry that parent with the prefix filter at the same cap and retain both independent outputs. That gate can also fire for draw-clock or depth risk. Inspect the verified signs and the moves before choosing a strategy. Never add reply counts for two different Black moves.

* On the public sample only ID 150 triggered this rule. It changed …Ng8 to …Nf5, went from 0/27 to 1/27 proved replies, and cut 1,403 pending histories to 171. This one position explains 1,232 of the aggregate decline of 1,238 pending histories. The root stayed open.
* In the rolling sample, 21 of 458 ordinary searches left 8,723 pending histories rejected by the prefix check. All 21 had **every** pending history blocked. The retry selected a different Black move in each case, with 101 verified replies out of 387 across those new moves. The old moves gave 0/429. No additional root closed at 2.11M. Total extra search and extraction time for these 21 was 8.24 seconds compared with 172.88 seconds summed over the 458 ordinary runs.
* Rolling ID 5923 shows why this is useful for scheduling. After `3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5 7.Nxg5 h5 8.Nxf7 Kxf7 9.h3 Kg6 10.Rh2 Kg7 11.Rh1`, the suggested …Kg6 would revisit a position. The guard chose …Qd7 and covered 17/18 replies at 2.11M. The sole pending path continued `12.Qc2 Qxh3 13.Rxh3 Nh6 14.Rxh5`.


## Two verified Black wins on an alternate 9...Kg6 plan

The deeper retry sample consists of **all 21** rolling roots with a rejected ordinary path at 2.11M. At the larger cap, 14 still triggered the gate. There was one full win at that cap and a second after one further child search. The latter is deliberately excluded from the matched counts above. [Both signed proofs](wins.sign) start after

```text
1.c4 b5 2.cxb5 d6 3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5
7.Nxg5 h5 8.Nxf7 Kxf7 9.h3 Kg6 10.Rh2
```

1. **10...Rh6 11.Rh1 Kg5**, ID 1592, 38,582 proof nodes. Ordinary search used all 21.1M slots choosing …Rh8 and blocked all 36 pending paths. The retry completed …Kg5 using 3,461,986 slots.
2. **10...Kg7 11.Rh1 Kf6**, ID 5923, 40,996 proof nodes. The 21.1M retry changed the earlier …Qd7 suggestion to …Kf6. It again covered 17/18 replies. The remaining six-ply path was `11...Kf6 12.b4 Qc8 13.e4 Qxc1 14.Qxh5`. An ordinary 42.2M-slot child search used 13,763,339 slots to close it in 0.91 seconds. The same budget on the earlier …Qd7 gap left six paths open. [extend.sh](extend.sh) composes the successful line and compares both trees byte for byte to the archive. [Child trials](children.tsv) list the two gap histories followed by variant, expansions, slots used, trees, pending paths, seconds and sign.

These wins cover **11.Rh1** under two separate Black moves. A proof after 10.Rh2 still requires every other legal White reply under one of those Black moves. The [three pending histories](../../bishop/lab/hpawn/advance/remaining) from the earlier 9...Nh6 strategy all diverge on move nine and stay open in this work. There is no new verdict for 9.h3, 3.b6 or 1.c4.

## Design and interpretation

* `sources` lists 348 repository files. [collect.sh](collect.sh) extracts 9,403 distinct histories longer than 41 characters, starting with `xc2c4` and excluding any `d1c2` move, even later in the line. After the safe-prefix check, [select.cpp](select.cpp) selects nonterminal Black turns. For each distinct placement and raw en passant target, it retains the largest quiet clock and breaks ties with the lexicographically first history. It orders histories by 64-bit FNV-1a, then by history, and retains all clocks ≥3 plus 64 each at clocks 0, 1 and 2. Two of the 438 have an immediate return. The 79 deeper roots are all immediate returns or clocks ≥4 plus the first 40 remaining clock-3 roots in sample order.
* A separate snapshot from two rolling search queues supplied 497,701 distinct histories before the same filters. The 458 retained roots all allow an immediate legal return to a prefix board. The frozen keys record every input for replay without access to the queues. They comprise 399 descendants of 3.b6 and 59 of 3.b3 after 1.c4 b5 2.cxb5 d6. These positions are correlated and selected for repetition risk. The evidence describes these searches only. The deeper, recovery and blocked sets reuse earlier positions.
* The [guard](../merge/nf3/next/prior.inc) remembers the constant-material, constant-pawn-mask suffix preceding the root. Equality requires identical piece types, colors, turn and literal en passant square, including uncapturable targets. The quiet clock is excluded from this recurrence test. It is a search heuristic. Both checkers still reconstruct the complete history, enforce mandatory captures and reject cycles or unsafe histories. No draws are inferred.
* Both variants target Black with profile 13, scale 5 and split height 6. A single GB10 host used one or two low-priority CPU workers and no GPU for these tests. The variant order alternates by pairs of IDs. Timing is the splitter's in-process search plus extraction time. It excludes startup and independent verification and is sensitive to other jobs. There is no throughput claim.
* [verify.sh](verify.sh) compares the array and bitboard signs of every emitted tree. On an incomplete split, [children.cpp](children.cpp) extracts the first pending move, enumerates all legal replies, and requests a forest of the root and safe reply histories. Both DAG verifiers check every emitted result from that exact history. Rejected reply histories remain in the denominator. A missing move or a completed tree has no partial-response denominator. A blocked path, open root or timeout remains unresolved.

## Reproduce

Run from the repository root on Linux with the usual week build prerequisites. Fresh output directories prevent stale evidence.

```bash
set -euo pipefail
week=bench/deterministic/week
d=$week/routes/prefix
t=$(mktemp -d)
w=$t/tools
CERT_NODES=2000000 bash "$week/build.sh" "$w"
bash "$d/result.sh" "$w"                             # replay both 11.Rh1 proofs
bash "$d/build.sh" "$w" "$t/bin"
bash "$d/collect.sh" "$w" "$t/bin" "$t/selection"
for sample in public deeper live blocked recovery; do
    bash "$d/repeat.sh" "$w" "$t/bin" "$sample" "$t/$sample"
done
bash "$d/extend.sh" "$w" "$t/bin" "$t/blocked" "$t/extension"

# One blocked position, with no changes to standard tools or databases
key=$(awk '$1==1592 {print $4}' "$d/live.keys")
bash "$d/retry.sh" "$w" "$t/bin" "$key" 21100000 "$t/retry"
```

`repeat.sh` runs one lane and compares all non-timing fields. [summary.awk](summary.awk) also works on each supplied TSV directly. Each `.keys` row holds ID, quiet clock, number of immediate returns and full UCI history. IDs belong to the same family of samples only. The two primary samples reuse some IDs. In the paired TSVs, the columns in order are

```text
id  variant  expansions  used_slots  tree_count  pending_paths  seconds  sign  move  legal_replies  proved_replies  blocked_paths
```

A sign of 1 means a verified Black win, −1 a verified White win, and 0 an unresolved position. A dash marks no partial move. The last column counts rejected pending histories when a partial Black move is available. Full histories start with `x` and retain promotions. The files with `wins` in their names contain both full certificates and matching independent checker outputs.
