# GPU scouts for the 1.c4 proof tree

On a 498-parent test, using sibling information to decide which CUDA searches to repeat cut elapsed time from **3.90 s to 2.10 s**. Both schedules closed the same 197 parents. A direct search on each parent found 202 in 1.53 s but missed five covered by the child search. We independently replayed all 207 distinct parent certificates. None settles 1.c4.

## Results

We used one GB10, the existing [resident CUDA worker](../../experiments/device/README.md), its read-only endgame index, counter128 and a 1.8-billion-slot arena. Each request used at most 480 positions. Every row below averages two runs. Clocks include queue waits, file handling, replay, parent composition when requested and both external checks. The service column measures time reported by the worker. The wall clock starts from prepared input and includes the final verification. Process startup and common dataset preparation are outside the timer. No other clients were suspended.

| Holdout, 498 parents | Verified parents | Mean expansions, millions | Service, s | Wall, s |
|---|---:|---:|---:|---:|
| A · Retry children independently | 197 | 353.50 | 3.228 | 3.898 |
| B · Retry by parent | 197 | 173.62 | 1.610 | 2.098 |
| C · Direct 512k | 189 | 29.22 | 0.356 | 0.404 |
| D · Direct 2M | 202 | 112.81 | 1.473 | 1.528 |

The A–B–B–A comparison gave **1.86×** throughput at equal verified parent coverage. The final 512k pass narrowed from 2,485–2,486 positions to 1,075. A produced 2,965 checked child histories per trial. B produced 2,472–2,473. For a library-building run, retaining those extra leaves may be valuable. C–D–D–C tested the direct alternatives separately. All 189 C results occurred in B and D. Ten outcomes were unique to D and five to the child methods. All 207 outcomes were wins for the parent mover, a substantial sampling bias. [Trial measurements](holdout.results.csv) and [per-round work](holdout.rounds.tsv) include the two timing scopes.

| Secondary, 612 parents | Verified parents | Mean expansions, millions | Service, s | Wall, s |
|---|---:|---:|---:|---:|
| B · Retry by parent | 214 | 30.22 | 0.437 | 0.751 |
| F · Screen parents before expanding | 215 | 34.15 | 0.660 | 0.837 |
| D · Direct 2M | 219 | 97.34 | 1.361 | 1.425 |

Order was B–F–D–D–F–B. Each method found four losses for the parent mover. D found all 219 outcomes in the union. B and F agreed on 212. Compared with D, F spent 41% less elapsed time and missed four outcomes. Here B had the highest closures per second. [Trial measurements](secondary.results.csv) and [per-round work](secondary.rounds.tsv) show why the first test alone cannot determine a universal policy.

**Use direct short probes for cheap guidance.** Escalate the few parents that could change an ancestor, then consider child searches for remaining obligations. The 512k direct baseline was particularly productive on these selected positions. These timings measure local parent closure, without a CPU comparator or an extrapolation to full opening time.

### What resisted all four policies

The 12 remaining child obligations in this snapshot under 15...Kd8 16.Rxe7 Kxe7 17.c7 Ra6 arose after 18.Ba3 or 18.c8=N. They are candidate branches across multiple Black choices. With two million slots each, counter128, material128, negamax128 and bands128 produced **zero certificates in 48 probes** across 14,593,419 reported expansions. See [raw scores](hard.tsv). Every one remains unknown in this test. The apparent speed on the broad queue gives no estimate of time to close this bottleneck.

### Selection and limits

These are historical workloads from the 1.c4 b5 2.cxb5 d6 line. We used 12,696 development histories from early waves below the two move orders converging after 15.fxg4. We selected sibling groups with all their pending replies present and no known replies, then excluded whole groups intersecting development FENs for the 7,264-history holdout. Development informed the sibling filter. We examined the holdout before the repeat timing test and before designing F. The 4,143 secondary histories are from other earlier scouting waves, including the 11...Qxc6 branch. We excluded overlapping parent positions and groups with overlapping child positions, ignoring fullmove number for this comparison. These are related tactical positions. They do not form a random sample of antichess or an independent test of opening strength. Small timing samples, concurrent clients and GPU scheduling limit precision.

The two compact books contain 426 distinct signed parents and 30,308 replay nodes. These are regression certificates, with no claim to first discovery. The two external programs traverse prefixes separately and share the project's rules and certificate replay code. Each trial was checked before counting. For offline verification we kept one short valid witness per parent and the signed membership of each trial. Per-trial proof sizes in the raw CSV refer to that trial's original witnesses.

## Interface

Build with the [week tools](../build.sh), or from the repository root on a Linux worker with C++20.

```bash
p=$PWD/bench/deterministic/week/gpu
d=$(mktemp -d)
g++ -O3 -std=c++20 "$p/scout.cpp" -o "$d/scout"
g++ -O3 -std=c++20 bench/deterministic/check.cpp -o "$d/check"
g++ -O3 -std=c++20 -I. bench/cluster/critical/campaign/audit.cpp -o "$d/audit"
bash "$p/smoke.sh" "$d/scout" "$d/check" "$d/audit"
bash "$p/verify.sh" "$d/check" "$d/audit"
```

The smoke test uses a fixture client. It covers transposition aliases, unknown scores, retries, rejected estimates, invalid response IDs, corrupted proofs, independent audit failure and upward composition. The second script checks the stored proofs, cohort separation and trial membership without a GPU.

For live runs set `OWNER` to the directory containing the existing `request` client and active service socket. The program never starts a server and fails closed on a failed request. Set `RESIDENT_SLOTS` to the actual arena size. The default is 480,000,000. Scratch paths must be new and free of whitespace. The supplied audit executable is specific to the d6 campaign.

```bash
args=("$OWNER" "$d/check" "$d/audit")
nice -n12 "$d/scout" "${args[@]}" "$d/quick" 64000 <tasks.tsv
nice -n12 "$d/scout" "${args[@]}" "$d/ladder" 8000,32000,128000,512000 <tasks.tsv
export RESIDENT_SLOTS=1800000000  # for a full-size worker only
nice -n12 bash "$p/hard.sh" "$d/scout" "${args[@]}" "$d/hard"
for dataset in holdout secondary;do
    nice -n12 bash "$p/paired.sh" "$d/scout" "${args[@]}" "$d/$dataset" "$dataset"
done
```

Each input row is a unique full UCI history starting with `x`, optionally followed by the fields below in order. Use tabs between fields. The history alone suffices.

1. Canonical six-field FEN, checked against replay from the initial board.
2. Desired outcome from the current mover's perspective, 1 or -1.
3. Nonnegative urgency, default 1.
4. Immediate parent history, one legal move shorter.

The initial budget covers all inputs once, with identical FENs coalesced by default. Set `SCOUT_SHARE_BOARD=1` to group proposals by piece placement, side to move and legal en passant rights. The worker searches the original FEN with the largest quiet clock. The resulting moves still need verification in every history. This [comparison of 47 decisions](../routes/shallow/h3/cover/) tests the flag together with a scheduler that chooses moves across multiple positions. Private request labels avoid the worker's short filename limit. Each alias receives its own full-prefix replay. A single budget performs no retries. Multiple comma-separated budgets run fresh independent probes in increasing order. The resident arena is reused. Search trees start over.

The ungrouped filter keeps misses with a smaller proof or disproof number of at most 64, a larger number at least twice as high and positive urgency. Priority favors lower estimates, higher urgency, transpositions and the desired direction. With a parent field, an exact child loss retires its siblings from further requests. For other parents, retry if at most two supplied gaps remain, their summed proof numbers are at most 64, or the individual disproof number is below the proof number and at most 32. The last cutoff is adjustable via `SCOUT_DN`. Gap counts here describe supplied inputs. Only the legal-move generator can establish complete coverage. `SCOUT_GROUP=0` disables sibling scheduling for the control arm. `SCOUT_PARENTS=0` skips parent materialization when an enclosing engine already propagates the checked children.

[focus.sh](focus.sh) implements arm F on a file of child histories. It first probes their parents at 64k. For unresolved parents with proof number at most 32 it spends 2M. If the new proof number is at most five and the position is still unknown, it schedules the supplied children at 8k, 64k and 512k with sibling filtering. This policy targets wins by the parent mover. Any signed output still needs a full witness.

### Files

Consume a run only after successful exit and a completed `COMPLETE` marker. A batch of all unknowns succeeds with empty proof files.

- `scores.tsv` is headerless and follows input order. Fields are history, proof number, disproof number, latest expansions, verified mover sign, last budget, attempts, cumulative expansions, first proof number, first disproof number and rejection count. The sign alone reports verification. Zero means unknown. For a rejected witness, final guidance is neutralized to 1 and 1.
- `trace.tsv` contains the first six fields per attempt, with raw estimates before neutralization. Aliases can share expansions. Sum the deduplicated `rounds.tsv` totals for resource accounting.
- `proofs.tsv` contains history and compact JSON. `signs.tsv` contains history, mover sign and replay node count. When enabled, `parents.tsv` and `parent-signs.tsv` contain separately checked compositions for the supplied immediate parents.
- `rounds.tsv` reports per-stage work and timing. `COMPLETE` includes final verification time and total elapsed microseconds. Neither score trends nor missing witnesses imply draws.

## Recovering a failed GPU request

Two live queues exited when the resident server disappeared during a large proof. The scout now retries client exits 3, 4 and 5 (connection, send or missing positive acknowledgment). A fresh directory isolates the retry from any partial score or proof files. Even a server-side rejection can appear as code 5, so the number of retries is bounded. The default ten delays total 303 seconds, excluding time spent inside the client. Set `SCOUT_RETRIES=0` to fail immediately. A malformed success response or either verifier failing still stops the job. Server startup is separate. No failed request establishes an outcome.

The [injected interruption](reconnect.sh) wrote a stale score, then issued one real request on each of four live workers. Both checkers accepted the same 19-node Black win after 15...Ka5 16.Kd3 on the 13...e5 line. [Measurements](reconnect.tsv) include the one-second delay in request and round times. Service time measures the acknowledged attempt alone. The reported request count includes failures. This tests recovery, without estimating a search speedup.

Run the first command offline after building the [week tools](../build.sh). The second requires a running resident server. Its output directory must be new.

```sh
p=bench/deterministic/week/gpu
w=$PWD/build/cluster-bin
bash "$p/smoke.sh" "$w/scout" "$w/check" "$w/bits"
bash "$p/reconnect.sh" "$w" "$OWNER" build/reconnect-test
```
