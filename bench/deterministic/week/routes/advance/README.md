# Six priority positions on four GB10s

The running scheduler now tries six more positions under **1.c4 b5 2.cxb5 d6**. Three give White alternative ways to defeat 3...axb6. The other three test attempts to refute 3.a4. The six assignments passed separate legal enumeration and independent replay of **224 supporting trees with 994,835 expanded nodes** on every worker. **No new third move was decided.** The evidence still does not establish a sub-week solution to 1.c4.

## What a successful search would establish

| Assignment | Rank | Position being searched | Effect of a win for the requested side |
|---|---:|---|---|
| reorder-c1 | 0 | White on move 17 with the king on c1 | Win against 3...axb6 |
| reorder-d1 | 1 | Same plan with the king on d1 | Win against 3...axb6 |
| reorder-e1 | 3 | Same plan with the king on e1 | Win against 3...axb6 |
| nh6-bh3 | 2 | Black after 9...Bh3 10.Rxh3 | Win against 3.a4 |
| g5-bh3 | 3 | Black after 9...g5 10.Bh3 Bxh3 11.Rxh3 | Win against 10.Bh3 |
| g5-rh4 | 0 | Black after 9...g5 10.Rh4 gxh4 11.Bh3 Bxh3 12.Nxh3 | Win against 11.Bh3 |

The [three king routes](../../b6/reorder/) are alternatives. The [two g5 targets](../../armsprint/g5/) must **both** succeed to justify that Black plan. Its large sibling graphs stay in the separate replay bundle, so the g5 tasks begin at their actual local ancestors. We never import a count, a table hint or an unfinished path as a winning tree. Use the g5 graph assembler for the final join. The [Nh6 route](../../armsprint/nh6/) uses all 41 earlier deviations and two more [bishop and knight captures](bh3.tsv) with 19 and 71 replay nodes. These two were found by the same four-layer scout as the g5 run with the suffix c8h3 in place of g7g5.

[The installer](advance.sh) starts with an empty book. For each strategy it reconstructs every opposing reply. It refuses an incomplete sibling set or duplicate endpoints. The installer holds the schedule lock during preview, compares the existing catalog with the original and uses a same-filesystem rename after replay. It saves the previous catalog in the installation directory. The new catalog contains 17 proposed strategies with 33 input histories. A route can cease to require work if the live book already proves an earlier position.

## First passes

The [capture script](capture.sh) checks each worker's CPU and GPU receipts and copies selected measurements. Install times on ranks 0 through 3 were 7.01, 5.84, 9.68 and 7.97 seconds respectively. Each new task's first repair attempt recorded 18 steps, with zero exact verdicts. The current policy's pending counts ranged from 1 to 2,511. In particular the single obligation on reorder-d1 was just **17.Kc2** with Black to play. A count of one can still hide an arbitrarily costly search.

| Worker | Sample GPU wave | Rounds | Queries | Direct proof rows | Sum of round times |
|---|---:|---:|---:|---:|---:|
| [0](rank0/gpu.tsv) | 521 | 152 | 38,912 | 14,341 | 70.61 s |
| [1](rank1/gpu.tsv) | 472 | 77 | 19,214 | 3,759 | 45.07 s |
| [2](rank2/gpu.tsv) | 368 | 152 | 38,091 | 6,962 | 193.95 s |
| [3](rank3/gpu.tsv) | 512 | 152 | 38,912 | 14,069 | 125.00 s |

These are completed service checks on a changing, shared queue. They span different positions and budgets, including work dispatched before the new routes. Proof rows may overlap and are not independent opening wins. The samples cannot measure a speedup. Each `first.tsv` gives the strategy name, history, target color, repair steps, mover result (zero means unknown), proof size, remaining policy gaps, graph size, book hits, book insertions, wave and initial assigned width. The timing files give elapsed seconds, user seconds, peak KiB and exit code.

## Two operational failures

* Rank 1 ran below the 157,000,000 KiB free-space cutoff for new GPU work. We [compressed the candidate lists](../../recovery/pack-queue.sh) in 1,160 completed historic scout batches. The [before and after byte counts](queue-sizes.tsv) total 9,052,149,088 and 332,740,565. The run took 27.51 elapsed seconds, 17.13 user seconds and 17,920 KiB peak RSS. The script checks the six-file receipt and compares the decoded archive with each original before replacing it. It does not touch active trials, proof archives or the ledger. Free space rose from 156,487,536 to 165,287,984 KiB during the run. CUDA resumed on wave 472.
* On ranks 0 and 3 a binary update left a live service with the Linux executable suffix ` (deleted)`. The old coordinator declined to use the resident memory when the path did not match. The [resident check](../../gpu/arena.sh) requires the expected executable path, a matching socket descriptor, a held owner lock and the original memory thresholds. We tested an executable replaced while the process was live, insufficient memory, unrelated processes and missing resources. Both workers completed sealed slices again without replacing the live service. An older coordinator still prints its own dispatch decision in `weekly.log`. Look for `resident reattached` in `cpu.log` and check the actual GPU slice receipt. New coordinators use the updated predicate directly.

## Reproduction

Run from the repository root on Linux with Bash, a C++23 compiler, SQLite, gzip and zstd. Offline tests use no GPU and no production database.

```bash
week=$PWD/bench/deterministic/week
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/routes/advance/test.sh" "$t/bin"
bash "$week/gpu/test-arena.sh"
bash "$week/recovery/test-pack-queue.sh"
bash "$week/test-policy.sh"
bash "$week/test-intermediate.sh" "$t/bin"
```

The installer test checks a missing pair of supporting proofs, a clean install and rejection of repeated activation. For a dry run with a new private book, use `bash "$week/routes/advance/advance.sh" "$t/bin" "$t/dry"`.

To extend the original worker schedule, run the following from each existing week state directory with absolute paths. Use a new log directory on the same filesystem. The existing [route setup](../enable.sh) must already be active.

```bash
mkdir rollout
/usr/bin/time -f '%e %U %M %x' -o rollout/time bash "$week/routes/advance/advance.sh" "$tools" rollout/run --install
# After each assigned route has run, select a completed CUDA wave.
bash "$week/routes/advance/capture.sh" rollout "$wave" report
```

An older running controller can use the new `round.sh` and `gpu/arena.sh` on its next wave by creating an empty `recheck.resident` file in the state directory. This only attaches to an existing service after checking both disk and memory headroom. Remove the marker to restore the parent controller's decision. The queue packer runs separately with `bash "$week/recovery/pack-queue.sh" "$pool" >sizes.tsv`. Read an archived list with `zstd -dc "$batch/candidates.zst"`.
