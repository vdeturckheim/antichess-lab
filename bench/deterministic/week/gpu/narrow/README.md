# Black beats 9.Na3 by changing the ninth move

After **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5**, this stage established independently checked Black wins against **19 of 21** White moves. The [follow-up proof against 9.Ne2](exchange/be6/) brings that to **20 of 21**, leaving only **9.Kc3**. A Black win here would eliminate this particular White strategy. There are alternatives on earlier moves.

The [earlier attempt](../../alternatives/bc6/pawn/qc7/) had covered 21 of 22 responses to 9.Na3 Qc7. Instead, **9.Na3 e5** wins. The first batch settled 21 of 22 replies to ...e5. In the second batch **10.Kc3 Qh4** [completed the strategy](rank0/child.sign). This does not establish the outcome after 9.Na3 Qc7 10.Kc3, a position also reachable after 9.Kc3 Qc7 10.Na3.

| White | Verified reply | Distinct states | Black choices | Longest line in plies | Wall seconds |
|---|---|---:|---:|---:|---:|
| 9.Na3 | e5 | 9,022 | 4,316 | 30 | 16.49 |
| 9.Kd3 | Qc7 | 3,662 | 1,750 | 32 | 5.65 |
| 9.Kd1 | Qc7 | 2,894 | 1,385 | 32 | 4.28 |
| 9.Ke1 | Qc7 | 2,666 | 1,273 | 32 | 9.48 |
| 9.Ke2 | e5 | 12,455 | 5,940 | 34 | 27.52 |

Only the first row adds a ninth move to our count. The last replaces the [43,105-state strategy](../../alternatives/bc6/pawn/black.sign) for Ke2 with a smaller one. We have no minimality or historical priority result.

## Choosing work

[choose.cpp](choose.cpp) ranks candidate Black moves by adding the estimated cost of every White response, then taking the least expensive Black plan. For an unsolved leaf the cost is ((pn+1)/(dn+1))^0.26 clipped to [0.1, 10]. The exponent and limits are heuristic. A positive scout result costs zero and a negative one blocks that route for scheduling. At each choice, up to four alternatives contribute requests. A request's weight is multiplied by the best cost divided by that alternative's cost and its one-based rank. We sum weights for equal boards, divide by the leaf price and issue at most one history per board per wave. A later wave can revisit that board along another history.

[run.sh](run.sh) probes two plies at a time on the resident CUDA worker. The scheduler can overlook winning lines, including after history filtering, and it can propose a strategy that fails replay. Search prices, table lookups and board matches have no authority in the verifier. The join must produce a strategy against every legal reply. The array and bitboard verifiers both start from the full opening history and must agree on the result, length and counts. An empty or failed check leaves the result unverified.

## Four concurrent GB10 workers

Each row below covers four different keys, one per rank. The direct control used one root request with the same scout retry policy and budget list. It can stop after the first budget. The scheduler can spend those budgets on thousands of descendants.

| Trial | Targets | Width | Waves allowed | Slot budgets per request | Direct solved | Scheduled solved |
|---|---|---:|---:|---|---:|---:|
| testRoll | Four known wins | 5 | 10 | 160000,1200000,7560000 | 0 | 4 |
| roll1 | Four branches after 2.d4, 9.Nf3 | 6 | 14 | 210000,1090000,4510000 | 0 | 0 |
| roll2 | Four moves after 15...Rh5 in the 9.Kc3 line | 4 | 13 | 305000,1580000,6940000 | 0 | 0 |
| roll3 | Na3, Kc3, Ne2 and a deeper Kb4 | 6 | 16 | 440000,2140000,8990000 | 0 | 1 |

**No equal-work speedup follows.** On 9.Na3 the direct probe stopped unresolved after 257,239 expansions in 0.39 seconds. The two scheduled batches used 178,999,717 expansions for 1,881 histories, with 8.48 seconds reported by CUDA. Of 12 experimental targets only one closed. These trials cannot predict the full opening's compute time.

Each rank has [timings and keys](rank0/cost.tsv), [wave totals](rank0/steps.tsv) and [raw scout counters](rank0/rounds.tsv). Wave zero indicates direct control. The timed commands include queueing and checks, excluding compilation, service startup and preparation of direct input. Peak KiB is process RSS from GNU time and excludes the separate GPU service. Dashes mark missing whole-command timing for roll1. Frontier rows describe one selected incomplete strategy. The number of verified trees includes wins for either side and may count the same position across histories. Costs can fluctuate under concurrent load.

## Reproduce on Linux

From the repository root with C++23, Bash, zstd and the [week dependencies](../../), run the offline replay. It compares the two schedulings that used a second batch and the three one-batch controls against the logged scores, checks five complete strategies and the 10.Kc3 subproof, and requires both verifiers to reject a truncated strategy. It also compares legal ninth moves with the two earlier inventories and the new result. To replay the earlier certificates separately see [pawn](../../alternatives/bc6/pawn/) and [qc7](../../alternatives/bc6/pawn/qc7/).

```bash
p=bench/deterministic/week
n=$p/gpu/narrow
w=$PWD/build/week-tools
bash "$p/build.sh" "$w"
bash "$n/replay.sh" "$w" build/replay-narrow
```

With an active [CUDA service](../) and its client in `OWNER`, the rank-zero discovery and direct control can be repeated in new directories. Change the key, width, wave count and budgets per row to repeat the other trials.

```bash
g++ -std=c++23 -O3 -I. "$n/choose.cpp" -o build/choose
key=$(awk '$1=="roll3"{print $2}' "$n/rank0/cost.tsv")
export BUDGETS=440000,2140000,8990000
/usr/bin/time -f '%e %M %x' bash "$n/run.sh" "$w" "$OWNER" \
    build/choose "$key" 6 16 build/roll3
echo "$key" | "$w/check" --positions | awk '{print $0"\t1"}' >build/input-direct
SCOUT_POLICY=counter128 SCOUT_PARENTS=0 /usr/bin/time -f '%e %M %x' \
    "$w/scout" "$OWNER" "$w/check" "$w/bits" build/direct "$BUDGETS" <build/input-direct
```
